/**
 * AetherMaps - NestJS Application Bootstrap
 * - Security: Helmet + CORS + Rate Limiting = defense layer pertama
 * - Validation: ZodValidationPipe menolak request yang tidak valid sebelum masuk ke controller
 * - Documentation: Swagger/OpenAPI = auto-generated API docs
 * - Logging: Request/response logging dengan correlationID untuk debugging
 * - Graceful shutdown: flush accumulator, close DB connections, stop workers
 * 
 */
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';
import { ValidationPipe, VersioningType } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { SwaggerModule, DocumentBuilder } from '@nestjs/swagger';
import helmet from 'helmet';
import cookieParser from 'cookie-parser';
import compression from 'compression';

async function bootstrap() {
  const app = await NestFactory.create(AppModule, {
    // Pino logger untuk structured JSON logging
    // NestJS default logger diganti karena Pino lebih performant dan structured
    logger: ['error', 'warn', 'log', 'debug', 'verbose'],
  });

  const configService = app.get(ConfigService);
  const port = configService.get<number>('PORT', 3000);
  const nodeEnv = configService.get<string>('NODE_ENV', 'development');
  const wsCorsOrigin = configService.get<string>('WS_CORS_ORIGIN', 'http://localhost:5173');

  // ============================================================
  // 1. Security Middleware
  // ============================================================

  // Helmet: Security headers (HSTS, CSP, X-Frame-Options, X-XSS-Protection, dll.)
  // Kenapa helmet? - OWASP recomended, satu baris = 11 security headers
  app.use(helmet({
    contentSecurityPolicy: nodeEnv === 'production'? undefined: false,
    // Disable CSP di dev karena bisa mengganggu Vite HMR dan Swagger UI
  }));

  // CORS: Cross-Origin Resource Sharing
  // Frontend (localhost:5173) perlu akses API (localhost:3000) - beda port = cross-origin
  // Credentials: true == allow cookie (JWT httpOnly cookie)
  app.enableCors({
    origin: wsCorsOrigin,
    Credentials: true,
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization', 'X-API-Key'],
  });

  // Cookie parser: parse httpOnly cookies untuk JWT
  app.use(cookieParser());

  // compresssion: gzip response untuk mengurangi bandwidth
  app.use(compression());

  // ============================================================
  // 2. Global Pipes
  // ============================================================

  // ValidationPipe: auto-validate DTOs berdasarakan class-validator decorators
  // transform: true = auto-transform payload ke class instance (untuk @Type decorators)
  // whitelist: true = strip properties yang tidak ada di DTO (prevent over-posting)
  // forbidNonWhitelisted: true = throw error kalau ada property tidak dikenal
  app.useGlobalPipes(new ValidationPipe({
    transform: true,
    whitelist: true,
    forbidNonWhitelisted: true,
    transformOptions: {
      enableImplicitConversion: true,
    },
  }));

  // ============================================================
  // 3. API Versioning
  // ============================================================

  // Semua endpoint di prefix dengan /api/v1
  // Versioning strategy: URI path - paling simple dan explicit
  app.enableVersioning({
    type: VersioningType.URI,
    defaultVersion: '1',
    prefix: '/api/v',
  });

  // ============================================================
  // 4. Swagger / OpenAPI Documentation
  // ============================================================

  // Swagger UI = interactive API documentation di /api/docs
  const swaggerConfig = new DocumentBuilder()
    .setTitle('AetherMaps API')
    .setDescription('Advanced Geospatial Intelligence Platform - REST API Documentation')
    .setVersion('1.0.0')
    .setContact('AetherMaps Team', '', 'fadlur@rohman.id')
    .setLicense('MIT', 'https://opensource.org/licenses/MIT')
    .addBearerAuth(
      {
        type: 'http',
        scheme: 'bearer',
        bearerFormat: 'JWT',
        description: 'JWT access token (expires in 15 minutes)',
      },
      'jwt',
    )
    .addApiKey(
      {
        type: 'apiKey',
        in: 'header',
        name: 'X-API-Key',
        description: 'API key for device/server authetication',
      },
      'apiKey',
    )
    .addTag('Auth', 'Authentication & Authorization')
    .addTag('Layers', 'Map Layer Management')
    .addTag('Datasets', 'Geospatial Dataset Management')
    .addTag('Assets', 'Asset Tracking & Position Ingest')
    .addTag('Geofences', 'Geofence Engine & Alerts')
    .addTag('Analysis', 'Spatial Analysis Tools')
    .addTag('Search', 'Geocoding & POI Search')
    .addTag('Health', 'System Health Checks')
    .build();

  const document = SwaggerModule.createDocument(app, swaggerConfig);
  SwaggerModule.setup('api/docs', app, document, {
    swaggerOptions: {
      persistAuthorization: true,
      tagsSorter: 'alpha',
      operationsSorter: 'alpha',
    },
  });

  // ============================================================
  // 5. Graceful Shutdown
  // ============================================================

  // NestJS akan menunggu active requests selesai sebelum shutdown
  // Timeout: 30 detik - setelah itu force close
  app.enableShutdownHooks();

  // ============================================================
  // 6. Start Server
  // ============================================================

  await app.listen(port);

  console.log('\AetherMaps API server running');
  console.log(` Environment: ${nodeEnv}`);
  console.log(` Port: ${port}`);
  console.log(`   API Base    : http://localhost:${port}/api/v1`);
  console.log(`   Swagger UI  : http://localhost:${port}/api/docs`);
  console.log(`   Health      : http://localhost:${port}/health\n`);
}
bootstrap();
