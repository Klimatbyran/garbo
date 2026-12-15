-- Manual Review triage: automated screening verdict per flag hit, keyed on the
-- same evidence fingerprint as review_flag_hits / review_flag_dismissals.
-- Written by Clark's reviewTriage worker; read by unearth-api for Goffer.

CREATE TABLE "review_flag_triage" (
    "id" TEXT NOT NULL,
    "flagKey" TEXT NOT NULL,
    "companyId" TEXT NOT NULL,
    "evidenceFingerprint" TEXT NOT NULL,
    "incidentKey" TEXT NOT NULL,
    "verdict" TEXT NOT NULL,
    "riskScore" INTEGER NOT NULL,
    "explanation" TEXT NOT NULL,
    "signals" JSONB NOT NULL DEFAULT '[]',
    "citations" JSONB NOT NULL DEFAULT '[]',
    "reportingChangeId" TEXT,
    "rulesVersion" TEXT NOT NULL,
    "promptVersion" TEXT,
    "model" TEXT,
    "costUsd" DOUBLE PRECISION,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "review_flag_triage_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "review_flag_triage_flagKey_companyId_evidenceFingerprint_key"
ON "review_flag_triage"("flagKey", "companyId", "evidenceFingerprint");

CREATE INDEX "review_flag_triage_companyId_idx"
ON "review_flag_triage"("companyId");

CREATE INDEX "review_flag_triage_verdict_riskScore_idx"
ON "review_flag_triage"("verdict", "riskScore");

ALTER TABLE "review_flag_triage"
ADD CONSTRAINT "review_flag_triage_companyId_fkey"
FOREIGN KEY ("companyId") REFERENCES "Company"("id")
ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "review_flag_triage"
ADD CONSTRAINT "review_flag_triage_reportingChangeId_fkey"
FOREIGN KEY ("reportingChangeId") REFERENCES "reporting_changes"("id")
ON DELETE SET NULL ON UPDATE CASCADE;
