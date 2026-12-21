-- AlterTable
ALTER TABLE "review_flag_hits" ADD COLUMN "sources" JSONB;

-- AlterTable
ALTER TABLE "review_suggestion_decisions" ADD COLUMN "reportingPeriodId" TEXT NOT NULL DEFAULT '',
ADD COLUMN "companyReportId" TEXT;

-- DropIndex
DROP INDEX "review_suggestion_decisions_flagKey_companyId_evidenceFinge_key";

-- CreateIndex
CREATE UNIQUE INDEX "review_suggestion_decisions_suggestion_key" ON "review_suggestion_decisions"("flagKey", "companyId", "evidenceFingerprint", "year", "metric", "reportingPeriodId");

-- AddForeignKey
ALTER TABLE "review_suggestion_decisions" ADD CONSTRAINT "review_suggestion_decisions_companyReportId_fkey" FOREIGN KEY ("companyReportId") REFERENCES "CompanyReport"("id") ON DELETE SET NULL ON UPDATE CASCADE;
