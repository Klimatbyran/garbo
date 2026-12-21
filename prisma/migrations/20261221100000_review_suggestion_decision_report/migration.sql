-- AlterTable
ALTER TABLE "review_suggestion_decisions" ADD COLUMN "companyReportId" TEXT;

-- AddForeignKey
ALTER TABLE "review_suggestion_decisions" ADD CONSTRAINT "review_suggestion_decisions_companyReportId_fkey" FOREIGN KEY ("companyReportId") REFERENCES "CompanyReport"("id") ON DELETE SET NULL ON UPDATE CASCADE;
