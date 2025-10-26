import axios from 'axios'

const api = axios.create({
  baseURL: '',
  headers: {
    'Content-Type': 'application/json'
  }
})

export async function getLobby(playerId = 'player_demo_1') {
  const res = await api.get(`/api/lobby/${encodeURIComponent(playerId)}`)
  return res.data
}

export async function getRooms() {
  const res = await api.get('/api/rooms')
  return res.data
}

export async function getTasks(playerId = 'player_demo_1') {
  const res = await api.get(`/api/tasks/${encodeURIComponent(playerId)}`)
  return res.data
}

export async function getLeaderboard(range = '24h') {
  const res = await api.get(`/api/leaderboard?range=${encodeURIComponent(range)}`)
  return res.data
}