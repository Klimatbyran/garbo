import {
  buildEarlyRegistryPayload,
  buildRegistryPayload,
  companyReportIdFromPeriodSaveResponse,
  isFutureReportingPeriod,
  resolveDocumentReportYear,
  splitFutureReportingPeriods,
} from '../src/workers/saveToAPI.utils'
import type { RegistrySaveJobData } from '../src/workers/saveToAPI.utils'

function makeJob(overrides: Partial<RegistrySaveJobData> & { url: string }): {
  data: RegistrySaveJobData
} {
  const defaultPeriod = {
    year: 2024,
    emissions: { scope1: { total: 1, unit: 'tCO2e' } },
  }
  return {
    data: {
      wikidata: { node: 'Q123' },
      companyName: 'Acme Corp',
      body: { reportingPeriods: [defaultPeriod] },
      ...overrides,
    },
  }
}

describe('buildRegistryPayload', () => {
  // ── Guards ──────────────────────────────────────────────────────────────────

  it('returns null when companyName is missing', () => {
    expect(
      buildRegistryPayload(
        makeJob({ url: 'https://company.com/report', companyName: undefined })
      )
    ).toBeNull()
  })

  it('omits wikidataId when node is not a Q-number', () => {
    const result = buildRegistryPayload(
      makeJob({
        url: 'https://company.com/report',
        wikidata: { node: 'not-a-qid' },
      })
    )
    expect(result).not.toBeNull()
    expect(result!.wikidataId).toBeUndefined()
    expect(result!.url).toBe('https://company.com/report')
  })

  it('builds payload without wikidata when node is omitted', () => {
    const result = buildRegistryPayload(
      makeJob({
        url: 'https://company.com/report-2024',
        wikidata: undefined,
      })
    )
    expect(result).not.toBeNull()
    expect(result!.wikidataId).toBeUndefined()
  })

  it('returns null when reportingPeriods is empty', () => {
    expect(
      buildRegistryPayload(
        makeJob({
          url: 'https://company.com/report',
          body: { reportingPeriods: [] },
        })
      )
    ).toBeNull()
  })

  // ── URL-only job (crawler-style: human URL, no S3, no pdfCache) ─────────────

  it('url-only: puts the human URL in `url`, leaves s3Url and sha256 undefined', () => {
    const result = buildRegistryPayload(
      makeJob({ url: 'https://company.com/report-2024' })
    )
    expect(result).not.toBeNull()
    expect(result!.url).toBe('https://company.com/report-2024')
    expect(result!.s3Url).toBeUndefined()
    expect(result!.sha256).toBeUndefined()
    expect(result!.reportYear).toBe('2024')
  })

  // ── S3-only job (pipeline cached PDF, no sourceUrl) ─────────────────────────

  it('s3-only: puts S3 URL in both `url` and `s3Url` when no human URL is available', () => {
    const result = buildRegistryPayload(
      makeJob({ url: 'https://storage.googleapis.com/garbo/abc.pdf' })
    )
    expect(result).not.toBeNull()
    expect(result!.url).toBe('https://storage.googleapis.com/garbo/abc.pdf')
    expect(result!.s3Url).toBe('https://storage.googleapis.com/garbo/abc.pdf')
  })

  // ── pdfCache with hash (pipeline-api provided sha256 + publicUrl) ───────────

  it('hash+s3: uses pdfCache sha256, promotes sourceUrl to url, and also stores it in sourceUrl', () => {
    const result = buildRegistryPayload(
      makeJob({
        url: 'https://storage.googleapis.com/garbo/abc.pdf',
        sourceUrl: 'https://company.com/report-2024',
        pdfCache: {
          publicUrl: 'https://storage.googleapis.com/garbo/abc.pdf',
          sha256: 'a'.repeat(64),
        },
      })
    )
    expect(result).not.toBeNull()
    expect(result!.url).toBe('https://company.com/report-2024')
    expect(result!.s3Url).toBe('https://storage.googleapis.com/garbo/abc.pdf')
    expect(result!.sha256).toBe('a'.repeat(64))
    expect(result!.sourceUrl).toBe('https://company.com/report-2024')
  })

  // ── Cross-column: old pipeline put human URL in sourceUrl, S3 URL in url ────

  it('cross-column: promotes sourceUrl to url, keeps it in sourceUrl, and puts job url in s3Url', () => {
    const result = buildRegistryPayload(
      makeJob({
        url: 'https://storage.googleapis.com/garbo/x.pdf',
        sourceUrl: 'https://company.com/sustainability-report',
      })
    )
    expect(result).not.toBeNull()
    expect(result!.url).toBe('https://company.com/sustainability-report')
    expect(result!.s3Url).toBe('https://storage.googleapis.com/garbo/x.pdf')
    expect(result!.sourceUrl).toBe('https://company.com/sustainability-report')
  })

  // ── reportYear derived from period ──────────────────────────────────────────

  it('uses max emissions/economy year among periods when no explicit documentReportYear', () => {
    const result = buildRegistryPayload(
      makeJob({
        url: 'https://company.com/report',
        body: {
          reportingPeriods: [
            { year: 2022, emissions: { scope1: { total: 1, unit: 'tCO2e' } } },
            { year: 2024, emissions: { scope1: { total: 1, unit: 'tCO2e' } } },
          ],
        },
      })
    )
    expect(result!.reportYear).toBe('2024')
  })

  it('ignores periods with only a year and no emissions or economy data', () => {
    const result = buildRegistryPayload(
      makeJob({
        url: 'https://company.com/report',
        body: {
          reportingPeriods: [
            { year: 2025, emissions: { scope1: { total: 1, unit: 'tCO2e' } } },
            { year: 2026 },
          ],
        },
      })
    )
    expect(result!.reportYear).toBe('2025')
  })

  it('falls back to max emissions year when chosen period has no year', () => {
    const result = buildRegistryPayload(
      makeJob({
        url: 'https://company.com/report',
        body: {
          reportingPeriods: [
            {},
            { year: 2023, emissions: { scope1: { total: 1, unit: 'tCO2e' } } },
            { year: 2024, emissions: { scope1: { total: 1, unit: 'tCO2e' } } },
          ],
        },
      })
    )
    expect(result!.reportYear).toBe('2024')
  })

  it('prefers reportURL from the period that matches sha256', () => {
    const result = buildRegistryPayload(
      makeJob({
        url: 'https://storage.googleapis.com/garbo/x.pdf',
        sourceUrl: 'https://company.com/annual',
        pdfCache: {
          publicUrl: 'https://storage.googleapis.com/garbo/x.pdf',
          sha256: 'b'.repeat(64),
        },
        body: {
          reportingPeriods: [
            {
              year: 2024,
              reportURL: 'https://company.com/annual',
              reportSha256: 'b'.repeat(64),
            },
          ],
        },
      })
    )
    expect(result!.url).toBe('https://company.com/annual')
    expect(result!.sha256).toBe('b'.repeat(64))
  })

  it('uses documentReportYear from job over a single comparison period year', () => {
    const result = buildRegistryPayload(
      makeJob({
        url: 'https://company.com/annual-report-2025.pdf',
        documentReportYear: '2025',
        body: {
          reportingPeriods: [{ year: 2024 }, { year: 2025 }],
        },
      })
    )
    expect(result!.reportYear).toBe('2025')
  })
})

describe('buildEarlyRegistryPayload', () => {
  it('upserts from PDF identity without wikidata', () => {
    const result = buildEarlyRegistryPayload({
      companyName: 'Acme Corp',
      url: 'https://company.com/report-2024',
    })
    expect(result).not.toBeNull()
    expect(result!.companyName).toBe('Acme Corp')
    expect(result!.url).toBe('https://company.com/report-2024')
    expect(result!.wikidataId).toBeUndefined()
    expect(result!.reportYear).toBe('2024')
  })

  it('includes wikidataId when present', () => {
    const result = buildEarlyRegistryPayload({
      companyName: 'Acme Corp',
      wikidata: { node: 'Q123' },
      url: 'https://company.com/report',
    })
    expect(result!.wikidataId).toBe('Q123')
  })

  it('returns null without company name or PDF URL', () => {
    expect(
      buildEarlyRegistryPayload({ companyName: 'Acme', url: '' })
    ).toBeNull()
    expect(
      buildEarlyRegistryPayload({
        url: 'https://company.com/report',
      })
    ).toBeNull()
  })
})

describe('companyReportIdFromPeriodSaveResponse', () => {
  it('reads companyReportId from a successful period save response', () => {
    expect(
      companyReportIdFromPeriodSaveResponse({
        ok: true,
        companyReportId: 'cm123abc',
        registryReportId: 'rep1',
      })
    ).toBe('cm123abc')
  })

  it('returns null when the field is missing or empty', () => {
    expect(companyReportIdFromPeriodSaveResponse({ ok: true })).toBeNull()
    expect(
      companyReportIdFromPeriodSaveResponse({ companyReportId: '  ' })
    ).toBeNull()
    expect(companyReportIdFromPeriodSaveResponse(null)).toBeNull()
  })
})

describe('resolveDocumentReportYear', () => {
  it('prefers explicit documentReportYear', () => {
    expect(
      resolveDocumentReportYear([{ year: 2023 }], {
        documentReportYear: '2025',
      })
    ).toBe('2025')
  })

  it('falls back to max data year among periods', () => {
    expect(
      resolveDocumentReportYear([
        { year: 2023, emissions: { scope1: { total: 1 } } },
        { year: 2025, emissions: { scope1: { total: 1 } } },
        { year: 2024, economy: { turnover: { value: 1 } } },
      ])
    ).toBe('2025')
  })

  it('uses endDate when period payloads omit year (pipeline save shape)', () => {
    expect(
      resolveDocumentReportYear([
        {
          startDate: '2024-01-01',
          endDate: '2024-12-31',
          emissions: { scope1: { total: 1 } },
        },
        {
          startDate: '2025-01-01',
          endDate: '2025-12-31',
          emissions: { scope1: { total: 2 } },
        },
      ])
    ).toBe('2025')
  })

  it('ignores periods with only a year and no emissions or economy data', () => {
    expect(
      resolveDocumentReportYear([
        { year: 2025, emissions: { scope1: { total: 1 } } },
        { year: 2026 },
      ])
    ).toBe('2025')
  })

  it('prefers max emissions year over a misleading year in the report URL', () => {
    expect(
      resolveDocumentReportYear(
        [
          { year: 2023, emissions: { scope1: { total: 1 } } },
          { year: 2024, emissions: { scope1: { total: 1 } } },
        ],
        {
          reportUrl: 'https://company.com/annual-report-2017.pdf',
        }
      )
    ).toBe('2024')
  })

  it('uses URL year only when periods have no usable data years', () => {
    expect(
      resolveDocumentReportYear([{}], {
        reportUrl: 'https://company.com/sustainability-report-2022.pdf',
      })
    ).toBe('2022')
  })
})

describe('future reporting periods', () => {
  const now = new Date('2026-12-12T12:00:00Z')

  it('flags a period whose endDate is after now', () => {
    expect(
      isFutureReportingPeriod(
        { startDate: '2027-01-01', endDate: '2027-12-31' },
        now
      )
    ).toBe(true)
  })

  it('keeps a period that already ended', () => {
    expect(
      isFutureReportingPeriod(
        { startDate: '2025-01-01', endDate: '2025-12-31' },
        now
      )
    ).toBe(false)
  })

  it('keeps a period that ended earlier today', () => {
    expect(isFutureReportingPeriod({ endDate: '2026-12-12' }, now)).toBe(false)
  })

  it('falls back to the explicit year when there is no endDate', () => {
    expect(isFutureReportingPeriod({ year: 2027 }, now)).toBe(true)
    expect(isFutureReportingPeriod({ year: 2026 }, now)).toBe(false)
  })

  it('does not drop periods with no usable date or year', () => {
    expect(isFutureReportingPeriod({}, now)).toBe(false)
    expect(isFutureReportingPeriod({ endDate: 'not a date' }, now)).toBe(false)
  })

  it('splits kept and dropped periods and preserves order', () => {
    const periods = [
      { endDate: '2024-12-31', id: 'a' },
      { endDate: '2027-06-30', id: 'b' },
      { endDate: '2025-12-31', id: 'c' },
    ]
    const { kept, dropped } = splitFutureReportingPeriods(periods, now)
    expect(kept.map((p) => p.id)).toEqual(['a', 'c'])
    expect(dropped.map((p) => p.id)).toEqual(['b'])
  })
})
