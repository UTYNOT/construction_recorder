// ui_kits/web/data.jsx — Obli web dashboard seed data
const WEB_ROWS = [
  { id: 'RFI-0429', tone: 'synced', status: 'Procore', subject: 'Rebar conflict at north stair landing — grid C4', loc: 'C4 / L2', spec: '03 30 00', assignee: 'Elena Voss', who: 'You', age: 'Just now', due: 'Thu', voice: true, priority: 'High' },
  { id: 'RFI-0428', tone: 'open', status: 'Open', subject: 'Rebar conflict at north stair landing', loc: 'C4 / L2', spec: '03 30 00', assignee: 'Elena Voss', who: 'Marcus Reyes', age: '8m', due: '2d', voice: true, priority: 'High' },
  { id: 'RFI-0427', tone: 'pending', status: 'In review', subject: 'Door 2-114 swing clashes with electrical panel', loc: 'B2 / L2', spec: '08 11 00', assignee: 'Tom Hale', who: 'Dana Liu', age: '1h', due: '3d', voice: true, priority: 'Med' },
  { id: 'RFI-0426', tone: 'open', status: 'Open', subject: 'Missing dim. for canopy steel embed plates', loc: 'A3 / Roof', spec: '05 12 00', assignee: 'Elena Voss', who: 'Pat Owens', age: '3h', due: 'Today', voice: false, priority: 'High' },
  { id: 'RFI-0425', tone: 'synced', status: 'Procore', subject: 'Confirm slab edge elevation at curtain wall', loc: 'A1 / L3', spec: '03 30 00', assignee: 'Tom Hale', who: 'Pat Owens', age: '1d', due: '4d', voice: false, priority: 'Med' },
  { id: 'RFI-0424', tone: 'answered', status: 'Closed', subject: 'Fire-rated assembly at mech room partition', loc: 'D1 / L1', spec: '09 21 00', assignee: 'Tom Hale', who: 'Marcus Reyes', age: '1d', due: '—', voice: true, priority: 'Low' },
  { id: 'RFI-0421', tone: 'answered', status: 'Closed', subject: 'Sleeve sizes for mechanical risers', loc: 'Riser 3', spec: '23 05 00', assignee: 'Elena Voss', who: 'Marcus Reyes', age: '2d', due: '—', voice: true, priority: 'Med' },
  { id: 'RFI-0419', tone: 'pending', status: 'In review', subject: 'Waterproofing detail at planter / slab junction', loc: 'C2 / Plaza', spec: '07 14 00', assignee: 'Tom Hale', who: 'Dana Liu', age: '3d', due: '1d', voice: false, priority: 'Med' },
];

const ACTIVITY = [
  { who: 'You', act: 'created this RFI from a voice note', time: 'Just now', tone: 'amber' },
  { who: 'Obli', act: 'detected spec 03 30 00 and grid C4 automatically', time: 'Just now', tone: 'neutral' },
  { who: 'System', act: 'synced to Procore project Mercer Tower', time: 'Just now', tone: 'synced' },
];

window.ObliWeb = window.ObliWeb || {};
Object.assign(window.ObliWeb, { WEB_ROWS, ACTIVITY });
