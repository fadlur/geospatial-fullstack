-- AetherMaps — PostgreSQL Initialization Script
-- File ini di-execute otomatis saat container PostgreSQL pertama kali start.
-- Docker PostgreSQL image mengeksekusi semua .sql/.sh di /docker-entrypoint-initdb.d/

-- ============================================================
-- 1. Enable PostGIS Extensions
-- ============================================================
-- PostGIS adalah ekstensi spatial yang menambahkan:
-- - Tipe data: GEOMETRY, GEOGRAPHY, POINT, LINESTRING, POLYGON, dll.
-- - Fungsi spatial: ST_DWithin, ST_Buffer, ST_Intersects, ST_ClusterDBScan, dll.
-- - Index spatial: GIST (R-Tree) untuk query performance

CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS postgis_topology;

-- pg_trgm untuk fuzzy text search (POI name search dengan typo tolerance)
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- pg_partman untuk automatic partition management (asset_positions monthly partitioning)
-- Note: pg_partman mungkin perlu di-install manual di production
-- CREATE EXTENSION IF NOT EXISTS pg_partman;

-- ============================================================
-- 2. Validate PostGIS Installation
-- ============================================================
SELECT PostGIS_Version();

-- ============================================================
-- 3. Set Default SRID (Spatial Reference System)
-- ============================================================
-- EPSG:4326 = WGS 84 — sistem koordinat GPS (latitude/longitude)
-- Semua geometry di aplikasi ini menggunakan SRID 4326
-- GEOGRAPHY type otomatis menggunakan WGS 84 ellipsoid untuk geodesic calculations

-- ============================================================
-- 4. Create Application User (optional, for production)
-- ============================================================
-- Untuk development, kita pakai user 'dev' yang sudah dibuat via env vars.
-- Untuk production, buat user dengan privileges yang minimal:
-- CREATE USER aethermaps_app WITH PASSWORD 'strong-password';
-- GRANT CONNECT ON DATABASE aethermaps TO aethermaps_app;
-- GRANT USAGE ON SCHEMA public TO aethermaps_app;
-- GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO aethermaps_app;

-- ============================================================
-- 5. Enable Row-Level Security (RLS) Support
-- ============================================================
-- RLS membutuhkan session variables untuk user context.
-- Application code (Prisma middleware) akan set variables ini sebelum query.
--
-- Example:
--   SET app.current_user_id = 'uuid';
--   SET app.current_user_role = 'editor';
--
-- RLS policies akan dibuat di migration Prisma.
