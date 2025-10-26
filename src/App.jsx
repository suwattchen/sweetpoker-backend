import React from 'react'
import { Routes, Route, Link } from 'react-router-dom'
import LobbyPage from './pages/LobbyPage'
import RoomsPage from './pages/RoomsPage'
import TasksPage from './pages/TasksPage'
import LeaderboardPage from './pages/LeaderboardPage'
import TablePage from './pages/TablePage'

function NavBar() {
  return (
    <nav className="bg-white border-b sticky top-0 z-10">
      <div className="max-w-3xl mx-auto px-4 py-3 flex items-center justify-between">
        <Link to="/" className="font-semibold text-lg">SweetPoker</Link>
        <div className="space-x-2 text-sm">
          <Link to="/rooms" className="text-slate-600">Rooms</Link>
          <Link to="/tasks" className="text-slate-600">Tasks</Link>
          <Link to="/leaderboard" className="text-slate-600">Leaderboard</Link>
          <Link to="/table" className="text-slate-600">Table</Link>
        </div>
      </div>
    </nav>
  )
}

export default function App() {
  return (
    <div className="min-h-screen flex flex-col">
      <NavBar />
      <main className="flex-1 max-w-3xl w-full mx-auto p-4">
        <Routes>
          <Route path="/" element={<LobbyPage />} />
          <Route path="/rooms" element={<RoomsPage />} />
          <Route path="/tasks" element={<TasksPage />} />
          <Route path="/leaderboard" element={<LeaderboardPage />} />
          <Route path="/table" element={<TablePage />} />
        </Routes>
      </main>
    </div>
  )
}