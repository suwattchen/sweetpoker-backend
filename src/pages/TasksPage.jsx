import React, { useEffect, useState } from 'react'
import { getTasks } from '../services/api'

function groupByCategory(tasks = []) {
  return tasks.reduce((acc, t) => {
    const cat = t.category || 'Uncategorized'
    if (!acc[cat]) acc[cat] = []
    acc[cat].push(t)
    return acc
  }, {})
}

export default function TasksPage() {
  const [groups, setGroups] = useState({})
  const [loading, setLoading] = useState(true)
  const playerId = 'player_demo_1'

  useEffect(() => {
    let cancelled = false
    async function load() {
      setLoading(true)
      try {
        const data = await getTasks(playerId)
        if (!cancelled) setGroups(groupByCategory(Array.isArray(data) ? data : []))
      } catch (err) {
        console.error('Failed to fetch tasks:', err)
      } finally {
        if (!cancelled) setLoading(false)
      }
    }
    load()
    return () => { cancelled = true }
  }, [])

  return (
    <div>
      <h1 className="text-2xl font-semibold mb-4">Tasks</h1>
      {loading ? (
        <div className="text-sm text-slate-600">Loading tasks...</div>
      ) : (
        <div className="space-y-4">
          {Object.keys(groups).length === 0 && (
            <div className="text-sm text-slate-600">No tasks found.</div>
          )}
          {Object.entries(groups).map(([category, tasks]) => (
            <section key={category} className="bg-white p-3 rounded shadow-sm">
              <div className="font-medium mb-2">{category}</div>
              <ul className="space-y-2 text-sm">
                {tasks.map((t) => (
                  <li key={t.id} className="flex justify-between items-center">
                    <div>
                      <div className="">{t.title}</div>
                      <div className="text-xs text-slate-500">{t.description}</div>
                    </div>
                    <div className="text-xs text-slate-600">{t.progress ?? ''}</div>
                  </li>
                ))}
              </ul>
            </section>
          ))}
        </div>
      )}
    </div>
  )
}