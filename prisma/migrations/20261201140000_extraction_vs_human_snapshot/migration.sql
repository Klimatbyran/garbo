-- Extraction vs human Accuracy: precomputed rollups + hit rows (refreshed by API CronJob).

CREATE TABLE "extraction_vs_human_runs" (
    "id" TEXT NOT NULL,
    "status" TEXT NOT NULL,
    "windowDays" INTEGER NOT NULL DEFAULT 120,
    "windowStart" TIMESTAMP(3),
    "computedAt" TIMESTAMP(3),
    "durationMs" INTEGER,
    "companyCount" INTEGER NOT NULL DEFAULT 0,
    "hitCount" INTEGER NOT NULL DEFAULT 0,
    "error" TEXT,
    "overall" JSONB,
    "byTag" JSONB,
    "byYear" JSONB,
    "byDataPoint" JSONB,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "extraction_vs_human_runs_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "extraction_vs_human_hits" (
    "id" TEXT NOT NULL,
    "companyId" TEXT NOT NULL,
    "companyName" TEXT NOT NULL,
    "wikidataId" TEXT,
    "tags" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "dataPointId" TEXT NOT NULL,
    "reportYear" INTEGER,
    "endDate" TIMESTAMP(3) NOT NULL,
    "outcome" TEXT NOT NULL,
    "discrepancyType" TEXT,
    "baselineValue" DOUBLE PRECISION,
    "currentValue" DOUBLE PRECISION,
    "humanActivityAt" TIMESTAMP(3) NOT NULL,
    "computedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "extraction_vs_human_hits_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "extraction_vs_human_hits_outcome_dataPointId_idx"
ON "extraction_vs_human_hits"("outcome", "dataPointId");

CREATE INDEX "extraction_vs_human_hits_dataPointId_idx"
ON "extraction_vs_human_hits"("dataPointId");

CREATE INDEX "extraction_vs_human_hits_reportYear_idx"
ON "extraction_vs_human_hits"("reportYear");

CREATE INDEX "extraction_vs_human_hits_companyId_idx"
ON "extraction_vs_human_hits"("companyId");

CREATE INDEX "extraction_vs_human_hits_humanActivityAt_idx"
ON "extraction_vs_human_hits"("humanActivityAt");

ALTER TABLE "extraction_vs_human_hits"
ADD CONSTRAINT "extraction_vs_human_hits_companyId_fkey"
FOREIGN KEY ("companyId") REFERENCES "Company"("id")
ON DELETE CASCADE ON UPDATE CASCADE;
