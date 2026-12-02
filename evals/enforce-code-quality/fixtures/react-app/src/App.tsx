import { useEffect, useState } from 'react'

export function App() {
  const [items, setItems] = useState<string[]>([])
  useEffect(() => {
    fetch('/api/items').then((r) => r.json()).then(setItems)
  })
  return <ul>{items.map((i) => <li>{i}</li>)}</ul>
}
