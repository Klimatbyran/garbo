-- Manual Review: reviewer decisions (accept, edit, reject) on report-check suggested values.
-- CreateTable
CREATE TABLE "review_suggestion_decisions" (
    "id" TEXT NOT NULL,
    "flagKey" TEXT NOT NULL,
    "companyId" TEXT NOT NULL,
    "evidenceFingerprint" TEXT NOT NULL,
    "year" TEXT NOT NULL,
    "metric" TEXT NOT NULL,
    "source" TEXT NOT NULL,
    "decision" TEXT NOT NULL,
    "storedValue" DOUBLE PRECISION NOT NULL,
    "suggestedValue" DOUBLE PRECISION NOT NULL,
    "appliedValue" DOUBLE PRECISION,
    "markedVerified" BOOLEAN NOT NULL DEFAULT false,
    "reasonCode" TEXT,
    "note" TEXT,
    "metadataId" TEXT,
    "userId" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "review_suggestion_decisions_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "review_suggestion_decisions_companyId_idx" ON "review_suggestion_decisions"("companyId");

-- CreateIndex
CREATE INDEX "review_suggestion_decisions_createdAt_idx" ON "review_suggestion_decisions"("createdAt");

-- CreateIndex
CREATE UNIQUE INDEX "review_suggestion_decisions_flagKey_companyId_evidenceFinge_key" ON "review_suggestion_decisions"("flagKey", "companyId", "evidenceFingerprint", "year", "metric");

-- AddForeignKey
ALTER TABLE "review_suggestion_decisions" ADD CONSTRAINT "review_suggestion_decisions_companyId_fkey" FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "review_suggestion_decisions" ADD CONSTRAINT "review_suggestion_decisions_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;
