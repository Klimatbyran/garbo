-- Goffer on/off/trickle switch for Clark's Review screening workers.
CREATE TYPE "ReviewScreeningMode" AS ENUM ('OFF', 'TRICKLE', 'NORMAL');

CREATE TABLE "review_screening_config" (
    "id" TEXT NOT NULL DEFAULT 'default',
    "verify_mode" "ReviewScreeningMode" NOT NULL DEFAULT 'OFF',
    "explain_mode" "ReviewScreeningMode" NOT NULL DEFAULT 'OFF',
    "verify_last_run_at" TIMESTAMP(3),
    "explain_last_run_at" TIMESTAMP(3),
    "updated_by" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "review_screening_config_pkey" PRIMARY KEY ("id")
);

INSERT INTO "review_screening_config" ("id", "updated_at")
VALUES ('default', CURRENT_TIMESTAMP)
ON CONFLICT ("id") DO NOTHING;
