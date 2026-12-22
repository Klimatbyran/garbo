-- Guided validation: tag presets, report holds, a log of checked values, and flags with their issue types.
-- New tables only; no existing table changes.
-- CreateTable
CREATE TABLE "validation_tag_presets" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "includeTags" TEXT[],
    "excludeTags" TEXT[],
    "shared" BOOLEAN NOT NULL DEFAULT false,
    "userId" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "validation_tag_presets_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "validation_holds" (
    "companyReportId" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "validation_holds_pkey" PRIMARY KEY ("companyReportId")
);

-- CreateTable
CREATE TABLE "validation_checks" (
    "id" TEXT NOT NULL,
    "submissionId" TEXT NOT NULL,
    "dataType" TEXT NOT NULL,
    "companyReportId" TEXT NOT NULL,
    "reportingPeriodId" TEXT,
    "datapointKind" TEXT NOT NULL,
    "datapointId" TEXT,
    "outcome" TEXT NOT NULL,
    "oldValue" JSONB,
    "newValue" JSONB,
    "reasonCode" TEXT,
    "note" TEXT,
    "userId" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "validation_checks_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "validation_issue_types" (
    "key" TEXT NOT NULL,
    "labelEn" TEXT NOT NULL,
    "labelSv" TEXT NOT NULL,
    "helpEn" TEXT,
    "helpSv" TEXT,
    "noteRequired" BOOLEAN NOT NULL DEFAULT false,
    "active" BOOLEAN NOT NULL DEFAULT true,
    "sortOrder" INTEGER NOT NULL DEFAULT 0,

    CONSTRAINT "validation_issue_types_pkey" PRIMARY KEY ("key")
);

-- CreateTable
CREATE TABLE "validation_flags" (
    "id" TEXT NOT NULL,
    "companyReportId" TEXT NOT NULL,
    "reportingPeriodId" TEXT,
    "dataType" TEXT,
    "datapointKind" TEXT,
    "datapointId" TEXT,
    "issueTypeKey" TEXT NOT NULL,
    "note" TEXT,
    "context" JSONB,
    "status" TEXT NOT NULL DEFAULT 'open',
    "createdById" TEXT NOT NULL,
    "resolvedById" TEXT,
    "resolutionNote" TEXT,
    "resolvedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "validation_flags_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "validation_tag_presets_userId_name_key" ON "validation_tag_presets"("userId", "name");

-- CreateIndex
CREATE INDEX "validation_holds_userId_idx" ON "validation_holds"("userId");

-- CreateIndex
CREATE INDEX "validation_checks_companyReportId_idx" ON "validation_checks"("companyReportId");

-- CreateIndex
CREATE INDEX "validation_checks_reportingPeriodId_idx" ON "validation_checks"("reportingPeriodId");

-- CreateIndex
CREATE INDEX "validation_checks_createdAt_idx" ON "validation_checks"("createdAt");

-- CreateIndex
CREATE INDEX "validation_flags_status_createdAt_idx" ON "validation_flags"("status", "createdAt");

-- CreateIndex
CREATE INDEX "validation_flags_companyReportId_idx" ON "validation_flags"("companyReportId");

-- CreateIndex
CREATE INDEX "validation_flags_reportingPeriodId_idx" ON "validation_flags"("reportingPeriodId");

-- AddForeignKey
ALTER TABLE "validation_tag_presets" ADD CONSTRAINT "validation_tag_presets_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "validation_holds" ADD CONSTRAINT "validation_holds_companyReportId_fkey" FOREIGN KEY ("companyReportId") REFERENCES "CompanyReport"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "validation_holds" ADD CONSTRAINT "validation_holds_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "validation_checks" ADD CONSTRAINT "validation_checks_companyReportId_fkey" FOREIGN KEY ("companyReportId") REFERENCES "CompanyReport"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "validation_checks" ADD CONSTRAINT "validation_checks_reportingPeriodId_fkey" FOREIGN KEY ("reportingPeriodId") REFERENCES "ReportingPeriod"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "validation_checks" ADD CONSTRAINT "validation_checks_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "validation_flags" ADD CONSTRAINT "validation_flags_companyReportId_fkey" FOREIGN KEY ("companyReportId") REFERENCES "CompanyReport"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "validation_flags" ADD CONSTRAINT "validation_flags_reportingPeriodId_fkey" FOREIGN KEY ("reportingPeriodId") REFERENCES "ReportingPeriod"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "validation_flags" ADD CONSTRAINT "validation_flags_issueTypeKey_fkey" FOREIGN KEY ("issueTypeKey") REFERENCES "validation_issue_types"("key") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "validation_flags" ADD CONSTRAINT "validation_flags_createdById_fkey" FOREIGN KEY ("createdById") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "validation_flags" ADD CONSTRAINT "validation_flags_resolvedById_fkey" FOREIGN KEY ("resolvedById") REFERENCES "User"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- Seed the issue types
INSERT INTO "validation_issue_types" ("key", "labelEn", "labelSv", "helpEn", "helpSv", "noteRequired", "sortOrder")
VALUES
  ('weird-reporting', 'Weird reporting', 'Konstig rapportering', 'The company reports in an unusual way, so it is unclear what to store.', 'Företaget rapporterar på ett ovanligt sätt, så det är oklart vad som ska sparas.', false, 10),
  ('inconsistent-numbers', 'Inconsistent numbers', 'Siffror som inte stämmer överens', 'The report shows different numbers for the same thing.', 'Rapporten visar olika siffror för samma sak.', false, 20),
  ('decision-needed', 'Decision needed', 'Beslut behövs', 'The team needs to decide how to handle this.', 'Teamet behöver bestämma hur detta ska hanteras.', false, 30),
  ('needs-outside-help', 'Needs outside help', 'Behöver extern hjälp', 'Someone outside the team, such as the company, has to answer.', 'Någon utanför teamet, till exempel företaget, behöver svara.', false, 40),
  ('report-problem', 'Problem with the report', 'Problem med rapporten', 'Wrong PDF, unreadable pages, or a report that does not open.', 'Fel PDF, oläsliga sidor eller en rapport som inte går att öppna.', false, 50),
  ('value-not-in-report', 'Value not in the report', 'Värdet finns inte i rapporten', 'A stored value could not be found in the report.', 'Ett sparat värde gick inte att hitta i rapporten.', false, 60),
  ('other', 'Other', 'Annat', 'Anything else. Describe it in the note.', 'Något annat. Beskriv det i anteckningen.', true, 70)
ON CONFLICT ("key") DO NOTHING;
