-- Tier 1 report check result, kept apart from the Tier 0 rule verdict so the
-- weekly rule rerun does not overwrite it.
ALTER TABLE "review_flag_triage" ADD COLUMN "verification" JSONB;
ALTER TABLE "review_flag_triage" ADD COLUMN "verifiedAt" TIMESTAMP(3);

-- Tier 2: when Clark queued reporting-changes extraction for an unexplained hit.
ALTER TABLE "review_flag_triage" ADD COLUMN "explanationSearchAt" TIMESTAMP(3);

CREATE INDEX "review_flag_triage_verifiedAt_idx" ON "review_flag_triage"("verifiedAt");
