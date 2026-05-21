import { PrismaClient } from "../generated/prisma/client.js";
import * as bcrypt from 'bcrypt';
import { v4 as uuidv4 } from 'uuid';

const prisma = new PrismaClient();

async function main() {
    // 1. Hash passwords
    const adminPassword = await bcrypt.hash('admin123', 12);

    // 2. Insert users (Prisma Client - no spatial data)
    const admin = await prisma.user.upsert({
        where: {email: 'admin@aethermaps.local'},
        update: {},
        create: {
            email: 'admin@aethermaps.local',
            passwordHash: adminPassword,
            displayName: 'Admin User',
            role: 'admin',
            lastLoginAt: undefined,
        },
    });

    // 3. Insert spatial data (raw SQL - because Prisma doesn't support geography types)
    await prisma.$executeRaw`
        INSERT INTO assets (id, user_id, name, asset_type, status, current_geom,
        current_heading, current_speed, last_position_at, created_at, updated_at)
        VALUES (
            ${uuidv4()}, ${admin.id}, 'Delivery Van A-12', 'vehicle'::"AssetType",
            'active'::"AssetStatus",
            'SRID=4326;POINT(106.8272 -6.1754)'::geography, 45, 34.2, NOW(), NOW(), NOW()
        )
    `;

    console.log('seed completed!');
}

main()
    .catch((e) => { console.error(e); process.exit(1);})
    .finally(async () => { await prisma.$disconnect();});