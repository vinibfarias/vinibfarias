export function buscar(notas, termo) {
  const t = termo.toLowerCase();
  return notas.filter((n) => n.titulo.toLowerCase().includes(t) || n.corpo.toLowerCase().includes(t));
}
