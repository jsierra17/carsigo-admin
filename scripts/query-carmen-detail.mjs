import { initializeApp, cert, getApps } from 'firebase-admin/app'
import { getFirestore } from 'firebase-admin/firestore'
import fs from 'fs'

const saPath = process.env.FIREBASE_SERVICE_ACCOUNT || 'C:\\Users\\todoo\\Downloads\\carsigo-9e508-firebase-adminsdk-fbsvc-01538051c8.json'
const sa = JSON.parse(fs.readFileSync(saPath, 'utf8'))
if (!getApps().length) initializeApp({ credential: cert(sa) })
const db = getFirestore()

const CARMEN = '17oKw6fEKDE7vkHZkHwe'

async function main() {
  // 1. FULL rate_cards for El Carmen
  console.log('=== RATE_CARDS COMPLETOS (El Carmen) ===')
  const cards = await db.collection('rate_cards').where('zone_id', '==', 'el-carmen-de-bolivar').get()
  cards.forEach(d => {
    console.log(`\n[${d.id}]`)
    console.log(JSON.stringify(d.data(), null, 2))
  })

  // 2. Full geofence document of El Carmen (sin boundary gigante)
  console.log('\n=== GEOFENCE El Carmen (campos, boundary resumido) ===')
  const z = await db.collection('geofences').doc(CARMEN).get()
  const data = z.data()
  const summary = { ...data }
  if (Array.isArray(summary.boundary)) {
    summary.boundary_points = summary.boundary.length
    summary.boundary_first5 = summary.boundary.slice(0, 5)
    summary.boundary_last2 = summary.boundary.slice(-2)
    delete summary.boundary
  }
  if (summary.boundaries) summary.boundaries = '(GeoJSON string, ' + String(summary.boundaries).length + ' chars)'
  if (summary.rings) summary.rings = JSON.stringify(summary.rings)
  if (summary.urban_polygons) {
    const up = summary.urban_polygons
    const keys = Object.keys(up)
    summary.urban_polygons_summary = keys.map(k => ({
      key: k,
      points: Array.isArray(up[k]) ? up[k].length : (up[k]?.length ?? '?')
    }))
    delete summary.urban_polygons
  }
  console.log(JSON.stringify(summary, null, 2))

  // 3. Bounding box del boundary (array {lat,lng})
  if (Array.isArray(data.boundary) && data.boundary.length) {
    let minLat=Infinity, maxLat=-Infinity, minLng=Infinity, maxLng=-Infinity
    for (const p of data.boundary) {
      const lat = p.lat ?? p[0], lng = p.lng ?? p[1]
      if (typeof lat!=='number'||typeof lng!=='number') continue
      minLat=Math.min(minLat,lat); maxLat=Math.max(maxLat,lat)
      minLng=Math.min(minLng,lng); maxLng=Math.max(maxLng,lng)
    }
    console.log('\n=== BOUNDING BOX boundary El Carmen ===')
    console.log(`lat: ${minLat.toFixed(6)} .. ${maxLat.toFixed(6)}`)
    console.log(`lng: ${minLng.toFixed(6)} .. ${maxLng.toFixed(6)}`)
    // compute approx span in km
    const kmLat = (maxLat-minLat)*111
    const kmLng = (maxLng-minLng)*111*Math.cos(((minLat+maxLat)/2)*Math.PI/180)
    console.log(`span: ~${kmLat.toFixed(1)} km N-S x ~${kmLng.toFixed(1)} km E-W`)
  }

  // 4. urban_polygons bounding boxes (each ring)
  if (data.urban_polygons) {
    console.log('\n=== URBAN_POLYGONS (anillos de servicio) ===')
    const up = data.urban_polygons
    const rings = Array.isArray(up) ? up : Object.values(up)
    rings.forEach((ring, i) => {
      if (!Array.isArray(ring)) { console.log(`  ring[${i}]: no array`); return }
      let minLat=Infinity, maxLat=-Infinity, minLng=Infinity, maxLng=-Infinity, n=0
      for (const p of ring) {
        const lat = p.lat ?? p[0], lng = p.lng ?? p[1]
        if (typeof lat!=='number'||typeof lng!=='number') continue
        minLat=Math.min(minLat,lat); maxLat=Math.max(maxLat,lat)
        minLng=Math.min(minLng,lng); maxLng=Math.max(maxLng,lng); n++
      }
      if (n===0) { console.log(`  ring[${i}]: 0 pts parseables`); return }
      console.log(`  ring[${i}]: ${n} pts | lat ${minLat.toFixed(5)}..${maxLat.toFixed(5)} lng ${minLng.toFixed(5)}..${maxLng.toFixed(5)}`)
    })
  }
}
main().catch(console.error)