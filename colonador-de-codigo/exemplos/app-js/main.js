import { buscar } from './busca.js';
const API = 'https://api.exemplo.com/v1/notas';
export async function iniciar(termo) {
  const resp = await fetch(`${API}?q=${encodeURIComponent(termo)}`);
  return buscar(await resp.json(), termo);
}
