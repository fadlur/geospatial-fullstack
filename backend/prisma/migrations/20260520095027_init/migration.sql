/*
  Warnings:

  - You are about to drop the `data_set` table. If the table is not empty, all the data it contains will be lost.

*/
-- DropForeignKey
ALTER TABLE "data_set" DROP CONSTRAINT "data_set_user_id_fkey";

-- DropForeignKey
ALTER TABLE "geo_features" DROP CONSTRAINT "geo_features_dataset_id_fkey";

-- DropIndex
DROP INDEX "idx_analysis_results_geom";

-- DropIndex
DROP INDEX "idx_asset_positions_geom";

-- DropIndex
DROP INDEX "idx_assets_geom";

-- DropIndex
DROP INDEX "idx_geo_features_geom";

-- DropIndex
DROP INDEX "idx_geo_features_props";

-- DropIndex
DROP INDEX "idx_geofence_alerts_asset_geom";

-- DropIndex
DROP INDEX "idx_geofences_geom";

-- DropTable
DROP TABLE "data_set";

-- CreateTable
CREATE TABLE "dataset" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "description" TEXT,
    "file_key" TEXT NOT NULL,
    "file_size_bytes" BIGINT NOT NULL,
    "file_format" "FileFormat" NOT NULL,
    "geometry_type" TEXT,
    "feature_count" INTEGER NOT NULL DEFAULT 0,
    "bbox" geography(Polygon, 4326),
    "srid" INTEGER NOT NULL DEFAULT 4326,
    "schema_json" JSONB NOT NULL DEFAULT '{}',
    "status" "DatasetStatus" NOT NULL DEFAULT 'processing',
    "error_message" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "dataset_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "dataset_user_id_idx" ON "dataset"("user_id");

-- CreateIndex
CREATE INDEX "dataset_status_idx" ON "dataset"("status");

-- AddForeignKey
ALTER TABLE "dataset" ADD CONSTRAINT "dataset_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "geo_features" ADD CONSTRAINT "geo_features_dataset_id_fkey" FOREIGN KEY ("dataset_id") REFERENCES "dataset"("id") ON DELETE CASCADE ON UPDATE CASCADE;
