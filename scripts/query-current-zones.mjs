import { initializeApp, cert, getApps } from 'firebase-admin/app'
import { getFirestore } from 'firebase-admin/firestore'
import fs from 'fs'

// Cargar service account
const saPath = process.env.FIREBASE_SERVICE_ACCOUNT || 'C:\\Users\\todoo\\Downloads\\carsigo-9e508-firebase-adminsdk-fbsvc-01538051c8.json'
const sa = JSON.parse(fs.readFileSync(saPath, 'utf8'))

if (!getApps().length) {
  initializeApp({ credential: cert(sa) })
}

const db = getFirestore()

async function main() {
  console.log('=== CONSULTANDO FIRESTORE ===\n')
  
  // 1. Geofences (zonas)
  console.log('--- GEOFENCES (ZONAS) ---')
  const zonesSnap = await db.collection('geofences').get()
  for (const doc of zonesSnap.docs) {
    const data = doc.data()
    console.log(`ID: ${doc.id}`)
    console.log(`  municipality_name: ${data.municipality_name}`)
    console.log(`  slug: ${data.slug}`)
    console.log(`  is_active: ${data.is_active}`)
    console.log(`  base_multiplier: ${data.base_multiplier}`)
    console.log(`  center_lat: ${data.center_lat}, center_lng: ${data.center_lng}`)
    console.log(`  urban_radius_km: ${data.urban_radius_km}`)
    console.log(`  rings: ${JSON.stringify(data.rings?.length ? data.rings : 'NO HAY')}`)
    console.log(`  boundary points: ${data.boundary?.length || 0}`)
    console.log(`  urban_polygons: ${data.urban_polygons ? Object.keys(data.urban_polygons).length : 0}`)
    console.log('')
  }
  
  // 2. Rate cards
  console.log('--- RATE_CARDS ---')
  const cardsSnap = await db.collection('rate_cards').get()
  for (const doc of cardsSnap.docs) {
    const d = doc.data()
    console.log(`ID: ${doc.id} | zone_id: ${d.zone_id} | vehicle_type: ${d.vehicle_type} | base_fare: ${d.base_fare} | per_km: ${d.per_km} | per_min: ${d.per_minute} | min_fare: ${d.min_fare} | active: ${d.is_active}`)
  }
  
  // 3. Rate schedules
  console.log('\n--- RATE_SCHEDULES ---')
  const schedSnap = await db.collection('rate_schedules').get()
  for (const doc of schedSnap.docs) {
    const d = doc.data()
    console.log(`ID: ${doc.id} | zone_id: ${d.zone_id} | vehicle_type: ${d.vehicle_type} | day_type: ${d.day_type} | shift_start: ${d.shift_start} | shift_end: ${d.shift_end} | shift_label: ${d.shift_label} | increase_pct: ${d.hourly_increase_percent} | active: ${d.is_active}`)
  }
  
  // 4. Dynamic pricing rules
  console.log('\n--- DYNAMIC_PRICING_RULES ---')
  const dynSnap = await db.collection('dynamic_pricing_rules').get()
  for (const doc of dynSnap.docs) {
    const d = doc.data()
    console.log(`ID: ${doc.id} | zone_id: ${d.zone_id} | type: ${d.rule_type} | day: ${d.day_of_week} | date: ${d.specific_date} | multiplier: ${d.multiplier} | active: ${d.is_active}`)
  }
  
  // 5. Drivers (driver_profiles)
  console.log('\n--- DRIVER_PROFILES ---')
  const drSnap = await db.collection('driver_profiles').get()
  console.log(`Total: ${drSnap.docs.length}`)
  for (const doc of drSnap.docs) {
    const d = doc.data()
    console.log(`  ${doc.id}: status=${d.status}, vehicle=${d.vehicle_type}, plate=${d.plate}, active=${d.is_available}`)
  }
}

main().catch(console.error)