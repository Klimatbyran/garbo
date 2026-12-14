import { PipelineJob, PipelineWorker } from '../lib/PipelineWorker'
import { apiFetch } from '../lib/api'
import { QUEUE_NAMES } from '../queues'
import { withCompanySaveLock } from '../lib/companySaveLock'
import { getCanonicalCompanyIdForThread } from '../lib/pipelineRunCompanyId'
import { syncReportRunCompanyReportId } from '../lib/reportRunPersistence'
import {
  companyReportIdFromPeriodSaveResponse,
  splitFutureReportingPeriods,
} from './saveToAPI.utils'
import { companyMutationPath } from '../lib/pipelineCompanyPath'

export interface SaveToApiJob extends PipelineJob {
  data: PipelineJob['data'] & {
    companyName?: string
    companyId: string
    body: any
    wikidata?: { node: string }
    apiSubEndpoint: string
    /** Original report URL when pipeline cached PDF to S3 (parsePdf). */
    sourceUrl?: string
    /** Cached/uploaded PDF storage metadata from pipeline-api (when available). */
    pdfCache?: {
      publicUrl?: string
      sha256?: string
    }
    documentReportYear?: string | number
  }
}

function removeNullValuesFromGarbo(
  data: any,
  preserveNullsInEmissions: boolean = false
): any {
  if (Array.isArray(data)) {
    const mapped = data.map((item) =>
      removeNullValuesFromGarbo(item, preserveNullsInEmissions)
    )

    //filtering out undefined values from arrays, but not nulls, if we are preserving nulls in emissions:
    return preserveNullsInEmissions
      ? mapped.filter((item) => item !== undefined)
      : mapped.filter((item) => item !== null && item !== undefined)
  } else if (typeof data === 'object' && data !== null) {
    const sanitizedObject = Object.entries(data).reduce(
      (acc, [key, value]) => {
        // For the emissions subtree, we preserve nulls and only remove undefined values
        if (key === 'emissions' && value && typeof value === 'object') {
          acc[key] = removeNullValuesFromGarbo(value, true)
          return acc
        }

        const sanitizedValue = removeNullValuesFromGarbo(
          value,
          preserveNullsInEmissions
        )
        //when working our way 'back up' from the bottom of the tree, we preserve children values that still have a null or a value.
        if (preserveNullsInEmissions) {
          if (sanitizedValue !== undefined) acc[key] = sanitizedValue
        } else {
          if (sanitizedValue !== null && sanitizedValue !== undefined)
            acc[key] = sanitizedValue
        }
        return acc
      },
      {} as Record<string, any>
    )

    if (preserveNullsInEmissions) {
      // In emissions subtree we never collapse empty objects to null
      return sanitizedObject
    }
    return Object.keys(sanitizedObject).length > 0 ? sanitizedObject : null
  } else {
    return data
  }
}

export const saveToAPI = new PipelineWorker<SaveToApiJob>(
  QUEUE_NAMES.SAVE_TO_API,
  async (job: SaveToApiJob) => {
    try {
      const { companyName, wikidata, body, apiSubEndpoint } = job.data
      const { companyId, source } = await getCanonicalCompanyIdForThread(
        job.data.threadId,
        job.data.companyId
      )
      if (companyId !== job.data.companyId) {
        job.log(
          `Using canonical companyId=${companyId} from ${source} for save (job had ${job.data.companyId})`
        )
      }

      // remove all null values except for emissions where we want them to be explicit
      const sanitizedBody = removeNullValuesFromGarbo(body)

      // Coerce emissions.scope3: null -> {} so API accepts "explicitly none this year"
      const coerceNullScope3ToEmptyObject = (emissions?: any) => {
        if (!emissions || typeof emissions !== 'object') return
        if (emissions.scope3 === null) emissions.scope3 = {}
      }

      if (Array.isArray(sanitizedBody?.reportingPeriods)) {
        // Never save periods that end in the future: the extraction can create
        // them by mistake (see issue #1191). Log them so a reviewer can see why.
        const { kept, dropped } = splitFutureReportingPeriods(
          sanitizedBody.reportingPeriods
        )
        if (dropped.length > 0) {
          job.log(
            `Dropped ${dropped.length} reporting period(s) dated in the future before saving: ${JSON.stringify(
              dropped.map((rp: any) => ({
                startDate: rp?.startDate,
                endDate: rp?.endDate,
                year: rp?.year,
              }))
            )}`
          )
          sanitizedBody.reportingPeriods = kept
        }

        for (const rp of sanitizedBody.reportingPeriods) {
          coerceNullScope3ToEmptyObject(rp.emissions)
        }
      }

      job.log(`Saving approved data for companyId:${companyId} company:${companyName} to API ${apiSubEndpoint}:
          ${JSON.stringify(sanitizedBody)}`)

      const method =
        apiSubEndpoint === 'tags' || apiSubEndpoint === 'registry-report-type'
          ? ('PATCH' as const)
          : undefined
      const endpoint =
        apiSubEndpoint === 'registry-report-type'
          ? '/reports/registry'
          : companyMutationPath(
              companyId,
              typeof apiSubEndpoint === 'string' &&
                apiSubEndpoint.trim().length > 0
                ? apiSubEndpoint.trim()
                : undefined
            )
      const chunk =
        typeof apiSubEndpoint === 'string' && apiSubEndpoint.trim().length > 0
          ? apiSubEndpoint.trim()
          : 'company'
      const saved = await withCompanySaveLock(companyId, async () => {
        const response = await apiFetch(endpoint, {
          body: sanitizedBody,
          ...(method && { method }),
          headers: {
            'X-Garbo-Chunk': chunk,
          },
        })

        if (response === null) {
          throw new Error(`API endpoint not found: ${endpoint}`)
        }

        return response
      })

      if (apiSubEndpoint === 'reporting-periods') {
        const companyReportId = companyReportIdFromPeriodSaveResponse(saved)
        if (companyReportId) {
          const updated = await syncReportRunCompanyReportId(
            job.data.threadId,
            companyReportId
          )
          if (updated > 0) {
            job.log(
              `ReportRun.companyReportId synced to ${companyReportId} after period save.`
            )
          }
        }
      }

      return { success: true }
    } catch (error) {
      console.error('API Save error:', error)
      const errorMessage = `An error occurred during the save process: ${
        error.message || 'Unknown error'
      }`
      job.log(errorMessage)

      try {
        await job.sendMessage({
          content: `❌ Error: Something went wrong while processing ${
            job.data.apiSubEndpoint
          } for ${job.data.companyName}: ${error.message || 'Unknown error'}`,
        })
      } catch (msgError) {
        console.error('Failed to send error message:', msgError)
      }

      throw error
    }
  }
)

export default saveToAPI
