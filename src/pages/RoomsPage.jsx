import React, { useEffect, useState } from 'react'
import { getRooms } from '../services/api'

export default function RoomsPage() {
  const [rooms, setRooms] = useState([])
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    let cancelled = false
    async function load() {
      setLoading(true)
      try {
        const data = await getRooms()
        if (!cancelled) setRooms(Array.isArray(data) ? data : [])
      } catch (err) {
        console.error('Failed to fetch rooms:', err)
      } finally {
        if (!cancelled) setLoading(false)
      }
    }
    load()
    return () => { cancelled = true }
  }, [])

  return (
    <div>
      <h1 className="text-2xl font-semibold mb-4">Rooms</h1>
      {loading ? (
        <div className="text-sm text-slate-600">Loading rooms...</div>
      ) : (
        <div className="space-y-3">
          {rooms.length === 0 && (
            <div className="text-sm text-slate-600">No rooms available.</div>
          )}
          {rooms.map((r) => (
            <div key={r.id} className="bg-white p-3 rounded shadow-sm flex justify-between items-center">
              <div>
                <div className="font-medium">{r.name || `Room ${r.id}`}</div>
                <div className="text-sm text-slate-500">Players: {r.players?.length ?? 0}</div>
              </div>
              <div className="text-right">
                <div className="text-sm text-slate-500">Min bankroll</div>
                <div className="font-semibold">{r.min_bankroll ?? '—'}</div>
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  )
}