-- Review feedback loop: reviewer outcomes as labels, and signal-weight proposals.
-- CreateTable
CREATE TABLE "review_triage_labels" (
    "id" TEXT NOT NULL,
    "flagKey" TEXT NOT NULL,
    "companyId" TEXT NOT NULL,
    "evidenceFingerprint" TEXT NOT NULL,
    "outcome" TEXT NOT NULL,
    "source" TEXT NOT NULL,
    "dismissalId" TEXT,
    "verdict" TEXT NOT NULL,
    "riskScore" INTEGER NOT NULL,
    "signals" JSONB NOT NULL DEFAULT '[]',
    "rulesVersion" TEXT NOT NULL,
    "decidedAt" TIMESTAMP(3) NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "review_triage_labels_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "review_signal_proposals" (
    "id" TEXT NOT NULL,
    "signalKey" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'OPEN',
    "currentAdjustment" INTEGER NOT NULL,
    "proposedAdjustment" INTEGER NOT NULL,
    "labelCount" INTEGER NOT NULL,
    "errorCount" INTEGER NOT NULL,
    "otherLabelCount" INTEGER NOT NULL,
    "otherErrorCount" INTEGER NOT NULL,
    "rationale" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,
    "decidedBy" TEXT,
    "decidedAt" TIMESTAMP(3),
    "revertedBy" TEXT,
    "revertedAt" TIMESTAMP(3),

    CONSTRAINT "review_signal_proposals_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "review_triage_labels_decidedAt_idx" ON "review_triage_labels"("decidedAt");

-- CreateIndex
CREATE UNIQUE INDEX "review_triage_labels_flagKey_companyId_evidenceFingerprint_key" ON "review_triage_labels"("flagKey", "companyId", "evidenceFingerprint");

-- CreateIndex
CREATE INDEX "review_signal_proposals_signalKey_status_idx" ON "review_signal_proposals"("signalKey", "status");

-- AddForeignKey
ALTER TABLE "review_triage_labels" ADD CONSTRAINT "review_triage_labels_companyId_fkey" FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE ON UPDATE CASCADE;


-- AlterTable: when Tier 0 last saw each hit open, so edit labels skip edits made after it disappeared.
ALTER TABLE "review_flag_triage" ADD COLUMN "lastSeenAt" TIMESTAMP(3);
