import type { Address } from "viem";
import { GitFork } from "lucide-react";
import { UniformTree148aAbi, UniformTree148aAddress } from "../contracts";
import { chain, publicClient } from "../lib/chain";
import { G, P, T, gd, many, none, same, who, type Ctx, type Product, type View } from "../studio/kit";

const address = UniformTree148aAddress[chain.id];
const load = (user: Address) => publicClient.readContract({ address: address!, abi: UniformTree148aAbi, functionName: "look", args: [user], authorizationList: undefined });
type Data = Awaited<ReturnType<typeof load>>;
const idea = (id: number, from: number, author: number, text: string, loved: number, remixes: number) => ({ id: BigInt(id), from: BigInt(from), author: P(author), text, loved: G(loved), remixes: BigInt(remixes) });
const sample: Data = { time: T, count: 8n, loved: G(1930), earned: G(86), mine: 2n, ideas: [idea(1, 0, 2, "A shared lift list for early lectures", 500, 3), idea(2, 1, 1, "Drivers save a seat for a friend", 320, 2), idea(3, 1, 3, "Vote on the pickup point", 210, 1), idea(4, 1, 4, "Night bus version", 180, 0), idea(5, 2, 5, "The friend brings breakfast", 400, 0), idea(6, 2, 6, "Swap seats for notes", 120, 0), idea(7, 3, 1, "Pickup moves with the rain", 200, 0), idea(8, 0, 7, "Borrow a charger map", 0, 0)] };

/** Lays the newest busy tree out by generation, with bigger leaves for ideas people love. */
function Tree({ ideas, me }: { ideas: Data["ideas"]; me: Address }) {
  const roots = ideas.filter((i) => !i.from), size = (id: bigint): number => 1 + ideas.filter((i) => i.from === id).reduce((n, i) => n + size(i.id), 0), root = [...roots].sort((a, b) => size(b.id) - size(a.id))[0];
  const rows: { i: Data["ideas"][number]; x: number; y: number; px: number; py: number }[] = [], width = (id: bigint): number => { const kids = ideas.filter((i) => i.from === id); return kids.length ? kids.reduce((n, k) => n + width(k.id), 0) : 1; };
  const place = (i: Data["ideas"][number], a: number, b: number, depth: number, px: number, py: number) => { const x = (a + b) / 2, y = 226 - depth * 62; if (depth > 3 || rows.length > 24) return; rows.push({ i, x, y, px, py }); let at = a; const kids = ideas.filter((k) => k.from === i.id), all = width(i.id); for (const k of kids) { const next = at + (b - a) * width(k.id) / all; place(k, at, next, depth + 1, x, y); at = next; } };
  if (root) place(root, 14, 326, 0, 170, 276);
  const top = Math.max(1, ...rows.map((r) => Number(r.i.loved)));
  return <svg className="tree" viewBox="0 0 340 290" role="img" aria-label={root ? "Ideas growing from: " + root.text : "A seed waiting to grow"}><path d="M0 276q170-26 340 0v14H0z" fill="var(--accent)" opacity=".35" />
    {rows.map((r) => <path key={"p" + r.i.id} d={"M" + r.px + " " + r.py + "C" + r.px + " " + (r.py - 34) + " " + r.x + " " + (r.y + 34) + " " + r.x + " " + r.y} fill="none" stroke="#7a4f24" strokeWidth={Math.max(3, 9 - (226 - r.y) / 30)} strokeLinecap="round" />)}
    {rows.map((r) => { const s = 11 + Number(r.i.loved) / top * 13, mine = same(r.i.author, me); return <g key={String(r.i.id)}><circle cx={r.x} cy={r.y} r={s} fill={mine ? "var(--spark)" : "var(--accent)"} stroke="#fff" strokeWidth="3" /><text x={r.x} y={r.y + 4.5} textAnchor="middle" fontSize="12.5" fontWeight="800" fill={mine ? "#17151c" : "#fff"}>{String(r.i.id)}</text></g>; })}
    {!root && <><ellipse cx="170" cy="262" rx="12" ry="8" fill="#7a4f24" /><path d="M170 256q-4-26 16-34-2 24-16 34" fill="var(--accent)" /></>}</svg>;
}

function view({ d, me }: Ctx<Data>): View {
  const field = (hint: string) => [{ key: "text", label: "The idea", kind: "text" as const, hint }];
  return {
    scene: <Tree ideas={d.ideas} me={me} />,
    stats: [["Ideas", String(d.count)], ["Love sent", gd(d.loved)], ["You’ve earned", gd(d.earned)]],
    title: d.mine ? "You have " + many(d.mine, "idea") + " growing" : "Plant or remix", text: d.mine ? "Yours are the golden ones. You earn when a remix of them is loved." : "Start something new, or take an idea below somewhere better.",
    acts: [d.earned > 0n && { label: "Collect " + gd(d.earned), done: "Collected", method: "collect" }, { label: "Plant a new idea", done: "It’s growing", method: "plant", fields: field("A shared lift list"), args: (f) => [0n, f.text("text")] }],
    list: { title: "Every idea", empty: "Nothing planted yet.", cards: [...d.ideas].reverse().slice(0, 24).map((i) => ({ id: String(i.id), title: i.id + ". " + i.text, value: i.loved ? gd(i.loved) : undefined, tag: i.from ? "Remix of " + i.from : "New idea", note: "by " + who(i.author, me) + " · " + many(i.remixes, "remix", "remixes"),
      acts: [{ label: "Remix it", done: "Your remix is growing", method: "plant", fields: field("Yours, with a twist"), args: (f) => [i.id, f.text("text")] }, !same(i.author, me) && { label: "Love it", done: "Shared with everyone behind it", method: "love", fields: [{ key: "amount", label: "Amount (G$)", kind: "gd", hint: "20" }], args: (f) => [i.id, f.gd("amount")], spend: (f) => f.gd("amount") }] })) },
  };
}

export const product: Product<Data> = { address, abi: UniformTree148aAbi, icon: GitFork, load, sample, view,
  layout: [["plate",["picture","words","scene"]],["leaves",["list"]],["press",["next","extra","stats","how"]]],
  how: [
  "Plant an idea, or remix one that’s already growing.",
  "Love an idea by sending it G$.",
  "The person who wrote it keeps 70%.",
  "20% goes to the idea it came from, and 10% to the one before that.",
  "A brand new idea has no parents, so its writer keeps it all."
] };
