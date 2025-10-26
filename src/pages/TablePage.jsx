import React, { useEffect, useState } from 'react'
import { io } from 'socket.io-client'

export default function TablePage() {
  const [connected, setConnected] = useState(false)
  const [events, setEvents] = useState([])

  useEffect(() => {
    // Connect to same origin Socket.io server. Change the URL if your backend is hosted elsewhere.
    const socket = io()

    function logEvent(evName, payload) {
      const entry = { time: new Date().toISOString(), event: evName, payload }
      setEvents(prev => [entry, ...prev].slice(0, 50))
      console.log('[Table Socket]', evName, payload)
    }

    socket.on('connect', () => {
      setConnected(true)
      logEvent('connect', { id: socket.id })
    })
    socket.on('disconnect', (reason) => {
      setConnected(false)
      logEvent('disconnect', { reason })
    })

    // Commonly the backend would emit domain events. Listen to a few likely names:
    socket.on('table:update', (data) => logEvent('table:update', data))
    socket.on('table:event', (data) => logEvent('table:event', data))
    // fallback: capture any event to inspect while developing
    socket.onAny((name, ...args) => {
      logEvent(name, args.length === 1 ? args[0] : args)
    })

    return () => {
      socket.disconnect()
    }
  }, [])

  return (
    <div>
      <h1 className="text-2xl font-semibold mb-4">Table (Socket.io)</h1>
      <div className="mb-3 text-sm text-slate-600">Connected: {connected ? 'Yes' : 'No'}</div>
      <div className="bg-white p-3 rounded shadow-sm">
        <div className="text-sm text-slate-500 mb-2">Recent events (most recent first)</div>
        <ul className="text-xs space-y-2 max-h-80 overflow-auto">
          {events.length === 0 && <li className="text-slate-500">No events yet — check the console.</li>}
          {events.map((e, idx) => (
            <li key={idx} className="border rounded p-2">
              <div className="text-[11px] text-slate-400">{e.time}</div>
              <div className="font-mono text-sm">{e.event}</div>
              <pre className="text-xs mt-1 whitespace-pre-wrap">{JSON.stringify(e.payload, null, 2)}</pre>
            </li>
          ))}
        </ul>
      </div>
    </div>
  )
}