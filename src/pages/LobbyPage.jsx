import React, { useEffect, useState } from 'react'
import { getLobby } from '../services/api'

const MODES = [
  { key: 'quick', label: 'Quick Play' },
  { key: 'cash', label: 'Cash Game' },
  { key: 'tournament', label: 'Tournament' },
  { key: 'practice', label: 'Practice' },
  { key: 'sitngo', label: 'Sit & Go' }
]

export default function LobbyPage() {
  const [player, setPlayer] = useState(null)
  const [loading, setLoading] = useState(true)
  const playerId = 'player_demo_1'

  useEffect(() => {
    let cancelled = false
    async function load() {
      setLoading(true)
      try {
        const data = await getLobby(playerId)
        if (!cancelled) setPlayer(data)
      } catch (err) {
        console.error('Failed to fetch lobby:', err)
      } finally {
        if (!cancelled) setLoading(false)
      }
    }
    load()
    return () => { cancelled = true }
  }, [])

  return (
    <div>
      <h1 className="text-2xl font-semibold mb-4">Lobby</h1>
      {loading ? (
        <div className="text-sm text-slate-600">Loading player...</div>
      ) : (
        <div className="space-y-4">
          <div className="bg-white p-4 rounded shadow-sm">
            <div className="flex items-center justify-between">
              <div>
                <div className="text-lg font-medium">{player?.name || 'Unknown Player'}</div>
                <div className="text-sm text-slate-500">ID: {player?.id || playerId}</div>
              </div>
              <div className="text-right">
                <div className="text-sm text-slate-500">Bankroll</div>
                <div className="font-semibold">{player?.bankroll ?? '—'}</div>
              </div>
            </div>
            <div className="mt-3 text-sm text-slate-600">
              Level: {player?.level ?? '—'} • XP: {player?.xp ?? '—'}
            </div>
          </div>

          <div className="grid grid-cols-2 gap-3">
            {MODES.map(m => (
              <button
                key={m.key}
                className="bg-white p-3 rounded text-center shadow-sm"
                onClick={() => console.log('Mode clicked', m.key)}
              >
                {m.label}
              </button>
            ))}
          </div>
        </div>
      )}
    </div>
  )
}