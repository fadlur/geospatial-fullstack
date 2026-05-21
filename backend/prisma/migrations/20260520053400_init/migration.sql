-- Enable PostGIS (diperlukan untuk tipe geography di shadow database dan main database)
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS postgis_topology;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- CreateEnum
CREATE TYPE "UserRole" AS ENUM ('admin', 'editor', 'viewer');

-- CreateEnum
CREATE TYPE "LayerType" AS ENUM ('base', 'data', 'custom');

-- CreateEnum
CREATE TYPE "SourceType" AS ENUM ('vector', 'raster', 'geojson', 'wms', 'tile');

-- CreateEnum
CREATE TYPE "FileFormat" AS ENUM ('geojson', 'shapefile', 'kml', 'gpx', 'csv');

-- CreateEnum
CREATE TYPE "DatasetStatus" AS ENUM ('uploading', 'processing', 'ready', 'error');

-- CreateEnum
CREATE TYPE "AssetType" AS ENUM ('vehicle', 'drone', 'person', 'bicycle', 'iot', 'vessel');

-- CreateEnum
CREATE TYPE "AssetStatus" AS ENUM ('active', 'idle', 'offline', 'maintenance');

-- CreateEnum
CREATE TYPE "GeofenceType" AS ENUM ('circle', 'polygon', 'corridor');

-- CreateEnum
CREATE TYPE "AlertType" AS ENUM ('enter', 'exit', 'dwell');

-- CreateEnum
CREATE TYPE "AnalysisType" AS ENUM ('buffer', 'proximity', 'route', 'cluster', 'intersection', 'union');

-- CreateTable
CREATE TABLE "users" (
    "id" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "password_hash" TEXT NOT NULL,
    "display_name" TEXT NOT NULL,
    "role" "UserRole" NOT NULL DEFAULT 'viewer',
    "avatar_url" TEXT,
    "preferences" JSONB NOT NULL DEFAULT '{}',
    "last_login_at" TIMESTAMPTZ NOT NULL,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ,

    CONSTRAINT "users_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "refresh_tokens" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "token_hash" TEXT NOT NULL,
    "expires_at" TIMESTAMPTZ NOT NULL,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "revoked_at" TIMESTAMPTZ,

    CONSTRAINT "refresh_tokens_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "api_keys" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "key_hash" TEXT NOT NULL,
    "scopes" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "rate_limit" INTEGER NOT NULL DEFAULT 1000,
    "last_used_at" TIMESTAMPTZ,
    "expires_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "revoked_at" TIMESTAMPTZ,

    CONSTRAINT "api_keys_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "map_layers" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "description" TEXT NOT NULL,
    "type" "LayerType" NOT NULL,
    "source_type" "SourceType" NOT NULL,
    "config" JSONB NOT NULL DEFAULT '{}',
    "style" JSONB NOT NULL DEFAULT '{}',
    "is_visible" BOOLEAN NOT NULL DEFAULT true,
    "opacity" DOUBLE PRECISION NOT NULL DEFAULT 1.0,
    "z_index" INTEGER NOT NULL DEFAULT 0,
    "min_zoom" INTEGER NOT NULL DEFAULT 0,
    "max_zoom" INTEGER NOT NULL DEFAULT 0,
    "attribution" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "map_layers_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "data_set" (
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

    CONSTRAINT "data_set_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "geo_features" (
    "id" TEXT NOT NULL,
    "dataset_id" TEXT NOT NULL,
    "feature_id" TEXT,
    "geometry" geography(Geometry, 4326) NOT NULL,
    "properties" JSONB NOT NULL DEFAULT '{}',
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "geo_features_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "assets" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "asset_type" "AssetType" NOT NULL,
    "status" "AssetStatus" NOT NULL DEFAULT 'offline',
    "metadata" JSONB NOT NULL DEFAULT '{}',
    "current_geom" geography(Point, 4326),
    "current_heading" DOUBLE PRECISION,
    "current_speed" DOUBLE PRECISION,
    "last_position_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "assets_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "asset_positions" (
    "id" TEXT NOT NULL,
    "asset_id" TEXT NOT NULL,
    "geom" geography(Point, 4326) NOT NULL,
    "heading" DOUBLE PRECISION,
    "speed" DOUBLE PRECISION,
    "altitude" DOUBLE PRECISION,
    "accuracy" DOUBLE PRECISION,
    "metadata" JSONB NOT NULL DEFAULT '{}',
    "recorded_at" TIMESTAMPTZ NOT NULL,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "asset_positions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "geofences" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "description" TEXT NOT NULL,
    "geofence_type" "GeofenceType" NOT NULL,
    "geometry" geography(Geometry, 4326) NOT NULL,
    "radius_meters" DOUBLE PRECISION,
    "buffer_meters" DOUBLE PRECISION,
    "rules" JSONB NOT NULL DEFAULT '{"enter": true, "exit": true, "dwell": false}',
    "dwell_seconds" INTEGER,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "alert_channels" JSONB NOT NULL DEFAULT '{"websocket":true, "webhook":false, "email":false}',
    "webhook_url" TEXT,
    "color" TEXT NOT NULL DEFAULT '#00E5FF',
    "opacity" DOUBLE PRECISION NOT NULL DEFAULT 0.3,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "geofences_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "geofence_assets" (
    "geofence_id" TEXT NOT NULL,
    "asset_id" TEXT NOT NULL,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "geofence_assets_pkey" PRIMARY KEY ("geofence_id","asset_id")
);

-- CreateTable
CREATE TABLE "geofence_alerts" (
    "id" TEXT NOT NULL,
    "geofence_id" TEXT NOT NULL,
    "asset_id" TEXT NOT NULL,
    "alert_type" "AlertType" NOT NULL,
    "asset_geom" geography(Point, 4326) NOT NULL,
    "is_resolved" BOOLEAN NOT NULL DEFAULT false,
    "resolved_at" TIMESTAMPTZ,
    "resolved_by" TEXT,
    "metadata" JSONB NOT NULL DEFAULT '{}',
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "geofence_alerts_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "analysis_results" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "analysis_type" "AnalysisType" NOT NULL,
    "input_params" JSONB NOT NULL,
    "result_geom" geography(Geometry, 4326),
    "result_json" JSONB NOT NULL DEFAULT '{}',
    "execution_ms" INTEGER,
    "is_saved" BOOLEAN NOT NULL DEFAULT false,
    "name" TEXT,
    "expires_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "analysis_results_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "audit_logs" (
    "id" TEXT NOT NULL,
    "user_id" TEXT,
    "action" TEXT NOT NULL,
    "resource" TEXT NOT NULL,
    "resource_id" TEXT,
    "changes" JSONB NOT NULL DEFAULT '{}',
    "ip_address" TEXT,
    "user_agent" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "audit_logs_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "users_email_key" ON "users"("email");

-- CreateIndex
CREATE INDEX "users_email_idx" ON "users"("email");

-- CreateIndex
CREATE INDEX "users_role_idx" ON "users"("role");

-- CreateIndex
CREATE INDEX "refresh_tokens_user_id_idx" ON "refresh_tokens"("user_id");

-- CreateIndex
CREATE INDEX "refresh_tokens_token_hash_idx" ON "refresh_tokens"("token_hash");

-- CreateIndex
CREATE INDEX "map_layers_user_id_idx" ON "map_layers"("user_id");

-- CreateIndex
CREATE INDEX "map_layers_type_idx" ON "map_layers"("type");

-- CreateIndex
CREATE INDEX "data_set_user_id_idx" ON "data_set"("user_id");

-- CreateIndex
CREATE INDEX "data_set_status_idx" ON "data_set"("status");

-- CreateIndex
CREATE INDEX "geo_features_dataset_id_idx" ON "geo_features"("dataset_id");

-- CreateIndex
CREATE INDEX "assets_user_id_idx" ON "assets"("user_id");

-- CreateIndex
CREATE INDEX "assets_status_idx" ON "assets"("status");

-- CreateIndex
CREATE INDEX "asset_positions_asset_id_idx" ON "asset_positions"("asset_id");

-- CreateIndex
CREATE INDEX "asset_positions_recorded_at_idx" ON "asset_positions"("recorded_at");

-- CreateIndex
CREATE INDEX "geofences_user_id_idx" ON "geofences"("user_id");

-- CreateIndex
CREATE INDEX "geofences_is_active_idx" ON "geofences"("is_active");

-- CreateIndex
CREATE INDEX "geofence_alerts_geofence_id_idx" ON "geofence_alerts"("geofence_id");

-- CreateIndex
CREATE INDEX "geofence_alerts_asset_id_idx" ON "geofence_alerts"("asset_id");

-- CreateIndex
CREATE INDEX "geofence_alerts_created_at_idx" ON "geofence_alerts"("created_at");

-- CreateIndex
CREATE INDEX "analysis_results_user_id_idx" ON "analysis_results"("user_id");

-- CreateIndex
CREATE INDEX "analysis_results_expires_at_idx" ON "analysis_results"("expires_at");

-- CreateIndex
CREATE INDEX "audit_logs_user_id_idx" ON "audit_logs"("user_id");

-- CreateIndex
CREATE INDEX "audit_logs_resource_resource_id_idx" ON "audit_logs"("resource", "resource_id");

-- CreateIndex
CREATE INDEX "audit_logs_created_at_idx" ON "audit_logs"("created_at");

-- AddForeignKey
ALTER TABLE "refresh_tokens" ADD CONSTRAINT "refresh_tokens_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "api_keys" ADD CONSTRAINT "api_keys_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "map_layers" ADD CONSTRAINT "map_layers_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "data_set" ADD CONSTRAINT "data_set_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "geo_features" ADD CONSTRAINT "geo_features_dataset_id_fkey" FOREIGN KEY ("dataset_id") REFERENCES "data_set"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "assets" ADD CONSTRAINT "assets_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "geofences" ADD CONSTRAINT "geofences_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "geofence_assets" ADD CONSTRAINT "geofence_assets_geofence_id_fkey" FOREIGN KEY ("geofence_id") REFERENCES "geofences"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "geofence_assets" ADD CONSTRAINT "geofence_assets_asset_id_fkey" FOREIGN KEY ("asset_id") REFERENCES "assets"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "geofence_alerts" ADD CONSTRAINT "geofence_alerts_geofence_id_fkey" FOREIGN KEY ("geofence_id") REFERENCES "geofences"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "geofence_alerts" ADD CONSTRAINT "geofence_alerts_asset_id_fkey" FOREIGN KEY ("asset_id") REFERENCES "assets"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "geofence_alerts" ADD CONSTRAINT "geofence_alerts_resolved_by_fkey" FOREIGN KEY ("resolved_by") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "analysis_results" ADD CONSTRAINT "analysis_results_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "audit_logs" ADD CONSTRAINT "audit_logs_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- Spatial GIST indexes (tidak bisa di-generate Prisma karena pakai USING GIST/GIN)
CREATE INDEX idx_geo_features_geom ON geo_features USING GIST (geometry);
CREATE INDEX idx_assets_geom ON assets USING GIST (current_geom);
CREATE INDEX idx_geofences_geom ON geofences USING GIST (geometry);
CREATE INDEX idx_asset_positions_geom ON asset_positions USING GIST (geom);
CREATE INDEX idx_geofence_alerts_asset_geom ON geofence_alerts USING GIST (asset_geom);
-- Nama tabel DataSet di-map ke "data_set" (bukan "datasets")
CREATE INDEX idx_datasets_bbox ON data_set USING GIST (bbox);
CREATE INDEX idx_analysis_results_geom ON analysis_results USING GIST (result_geom);

-- GIN index untuk JSONB property queries
CREATE INDEX idx_geo_features_props ON geo_features USING GIN (properties jsonb_path_ops);

-- Partial index untuk geofence alerts yang belum resolved
CREATE INDEX idx_geofence_alerts_unresolved ON geofence_alerts(geofence_id, is_resolved) WHERE is_resolved = FALSE;
