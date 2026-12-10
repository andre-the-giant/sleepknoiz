#!/bin/sh
# Writes $2/index.html: every candidate loop from the manifest, grouped by sound, to listen and choose.
set -eu
MANIFEST="$1"; OUT="$2"
{
cat <<'HTML'
<!DOCTYPE html>
<html lang="fr"><head><meta charset="utf-8"><title>Sleepknoiz · boucles à écouter</title>
<style>
:root{color-scheme:dark;--bg:#0B0C0E;--s:#1A1C20;--t:#F2F4F7;--t2:#A1A8B3;--h:rgba(226,232,240,.1)}
body{background:var(--bg);color:var(--t);font:15px/1.45 -apple-system,system-ui,sans-serif;max-width:980px;margin:40px auto;padding:0 20px}
h1{font:400 30px "New York",Georgia,serif;margin:0 0 4px}h2{font:400 20px "New York",Georgia,serif;margin:32px 0 8px}
p{color:var(--t2);margin:4px 0}
.row{display:grid;grid-template-columns:1fr auto;gap:6px 16px;background:var(--s);border:1px solid var(--h);border-radius:16px;padding:14px 16px;margin:8px 0}
.meta{color:var(--t2);font-size:13px}audio{width:100%;grid-column:1/-1;height:36px}
select{background:var(--bg);color:var(--t);border:1px solid var(--h);border-radius:10px;padding:4px 8px}
button{background:var(--t);color:var(--bg);border:0;border-radius:10px;padding:10px 16px;font:500 15px system-ui;cursor:pointer;margin-top:24px}
textarea{width:100%;height:140px;background:var(--s);color:var(--t);border:1px solid var(--h);border-radius:10px;margin-top:8px}
</style></head><body>
<h1>Boucles à écouter</h1>
<p>Chaque lecteur joue la boucle deux fois, exactement comme l'app : <b>le raccord est au milieu</b>. Écoute au casque, surtout autour du milieu, et choisis la meilleure version de chaque son.</p>
<p>« Garder » = elle va dans l'app. « Non » = on oublie. Ajoute une note si tu entends un défaut (voix, avion, raccord, son trop fort).</p>
<div id="list"></div>
<button id="copy">Copier mon choix</button>
<textarea id="out" placeholder="Ton choix apparaîtra ici, colle-le dans Claude."></textarea>
<script>
const items=[
HTML
grep -v '^#' "$MANIFEST" | while IFS="$(printf '\t')" read -r id src length mode start gain chans credit; do
  [ -n "$id" ] || continue
  [ -f "$OUT/preview/$id.m4a" ] || continue
  printf '["%s","%s","%s"],\n' "$id" "$credit" "$(du -h "$OUT/$id.m4a" | cut -f1 | tr -d ' ')"
done
cat <<'HTML'
];
const saved=JSON.parse(localStorage.getItem("sk-loops")||"{}");
const list=document.getElementById("list");let cur="";
items.forEach(([id,credit,size])=>{
  const slot=id.split("--")[0];
  if(slot!==cur){cur=slot;const h=document.createElement("h2");h.textContent=slot;list.append(h);}
  const r=document.createElement("div");r.className="row";
  r.innerHTML=`<div><b>${id.split("--")[1]}</b><div class="meta">${credit} · ${size} dans l'app</div></div>
  <span><select><option value="">À écouter</option><option>Garder</option><option>Non</option></select>
  <input placeholder="note" style="background:#0B0C0E;color:#F2F4F7;border:1px solid rgba(226,232,240,.1);border-radius:10px;padding:4px 8px"></span>
  <audio controls preload="none" src="preview/${id}.m4a"></audio>`;
  list.append(r);
  const [s,n]=r.querySelectorAll("select,input");const v=saved[id]||{};s.value=v.c||"";n.value=v.n||"";
  const save=()=>{saved[id]={c:s.value,n:n.value};localStorage.setItem("sk-loops",JSON.stringify(saved));};
  s.onchange=save;n.oninput=save;
});
document.getElementById("copy").onclick=()=>{
  const t=items.map(([id])=>saved[id]&&(saved[id].c||saved[id].n)?`${saved[id].c||"?"}: ${id}${saved[id].n?" ("+saved[id].n+")":""}`:null).filter(Boolean).join("\n")||"(rien de choisi)";
  document.getElementById("out").value=t;navigator.clipboard?.writeText(t);
};
</script></body></html>
HTML
} > "$OUT/index.html"
