import React, { useEffect, useState } from 'react'
import { getLeaderboard } from '../services/api'

export default function LeaderboardPage() {
  const [players, setPlayers] = useState([])
  const [loading, setLoading] = useState(true)
  const range = '24h'

  useEffect(() => {
    let cancelled = false
    async function load() {
      setLoading(true)
      try {
        const data = await getLeaderboard(range)
        if (!cancelled) setPlayers(Array.isArray(data) ? data.slice(0, 10) : [])
      } catch (err) {
        console.error('Failed to fetch leaderboard:', err)
      } finally {
        if (!cancelled) setLoading(false)
      }
    }
    load()
    return () => { cancelled = true }
  }, [])

  return (
    <div>
      <h1 className="text-2xl font-semibold mb-4">Leaderboard ({range})</h1>
      {loading ? (
        <div className="text-sm text-slate-600">Loading leaderboard...</div>
      ) : (
        <div className="bg-white rounded shadow-sm p-3">
          <ol className="space-y-2">
            {players.length === 0 && <div className="text-sm text-slate-600">No entries.</div>}
            {players.map((p, idx) => (
              <li key={p.id || p.name || idx} className="flex justify-between items-center">
                <div className="flex items-center space-x-3">
                  <div className="w-8 text-sm font-medium">{idx + 1}</div>
                  <div>
                    <div className="font-medium">{p.name || 'Anonymous'}</div>
                    <div className="text-xs text-slate-500">ID: {p.id ?? '—'}</div>
                  </div>
                </div>
                <div className="font-semibold">{p.score ?? p.winnings ?? '—'}</div>
              </li>
            ))}
          </ol>
        </div>
      )}
    </div>
  )
}