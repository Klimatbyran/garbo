import { describe, it, expect } from '@jest/globals'
import {
  CALLBACK_HAND_OFF_KEEP_AGE_S,
  withCallbackHandOffJobOpts,
  withPipelineJobOpts,
} from './pipelineJobOptions'

describe('pipelineJobOptions', () => {
  it('keeps company jobs forever on complete', () => {
    expect(withPipelineJobOpts().removeOnComplete).toBe(false)
  })

  it('age-caps callbackUrl hand-off jobs for Redis eviction', () => {
    const opts = withCallbackHandOffJobOpts({ attempts: 3 })
    expect(opts.removeOnComplete).toEqual({
      age: CALLBACK_HAND_OFF_KEEP_AGE_S,
    })
    expect(opts.removeOnFail).toEqual({
      age: CALLBACK_HAND_OFF_KEEP_AGE_S,
    })
    expect(opts.attempts).toBe(3)
    expect(CALLBACK_HAND_OFF_KEEP_AGE_S).toBe(24 * 60 * 60)
  })
})
