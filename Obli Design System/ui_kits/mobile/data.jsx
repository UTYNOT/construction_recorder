// ui_kits/mobile/data.jsx — Obli field app data model
(function () {
  const PROJECT = { name: 'Mercer Tower', code: '1234', tool: 'RFIs', sub: 'Sandbox Test Project' };

  const TRANSCRIPT = "North stair landing — we've got a rebar conflict at grid C4, level two. The number five bars from the shear wall are landing right where the stair stringer connects. Need engineering to confirm the revised layout before we pour Thursday.";

  // RFI draft Obli generates from the voice note above.
  // source: 'voice' (high confidence), 'suggested' (auto), 'needs' (user must fill)
  // req: required field (red asterisk in Procore)
  const RFI_FIELDS = {
    subject:   { label: 'Subject', value: 'Rebar conflict at north stair landing — Grid C4', source: 'voice', req: true, type: 'text' },
    question:  { label: 'Question', value: "The #5 bars from the shear wall conflict with the stair stringer connection at the north stair landing (Grid C4, Level 2). Please confirm the revised rebar layout before the scheduled pour on Thursday.", source: 'voice', req: true, type: 'area' },
    number:    { label: 'Number', value: '1', source: 'suggested', req: true, type: 'text' },
    dueDate:   { label: 'Due Date', value: '06 / 14 / 2026', source: 'voice', req: true, type: 'text' },
    assignees: { label: 'Assignees', value: 'Elena Voss', source: 'voice', req: true, type: 'person' },
    rfiManager:{ label: 'RFI Manager', value: '', source: 'needs', req: true, type: 'person',
                 options: ['Sam Carter (you)', 'Priya Nair', 'Dana Liu'] },
    location:  { label: 'Location', value: 'Grid C4 · Level 2', source: 'voice', req: false, type: 'text' },
    spec:      { label: 'Specification', value: '03 30 00 — Cast-in-Place Concrete', source: 'voice', req: false, type: 'text' },
    drawing:   { label: 'Drawing Number', value: 'S-204', source: 'voice', req: false, type: 'text' },
    reference: { label: 'Reference', value: 'S-204 Rev 3', source: 'voice', req: false, type: 'text' },
    schedule:  { label: 'Schedule Impact', value: 'Yes — pour at risk', source: 'voice', req: false, type: 'text' },
    cost:      { label: 'Cost Impact', value: 'Yes — TBD', source: 'voice', req: false, type: 'text' },
    contractor:{ label: 'Responsible Contractor', value: '', source: 'needs', req: false, type: 'text',
                 options: ['Apex Concrete', 'Ironclad Rebar Co.', 'Meridian Steel'] },
    costCode:  { label: 'Cost Code', value: '', source: 'needs', req: false, type: 'text',
                 options: ['03-300 Concrete', '05-120 Structural Steel', '01-000 General'] },
    stage:     { label: 'RFI Stage', value: '', source: 'needs', req: false, type: 'text',
                 options: ['Design', 'Construction', 'Closeout'] },
  };

  // Seed recordings for the Records tab — varied statuses.
  const RECORDINGS = [
    { id: 'rec-3', title: 'Door 2-114 swing clashes with electrical panel', dur: '0:42', time: '2h ago',
      status: 'pending', rfi: 'RFI-0427', ballInCourt: 'Elena Voss', loc: 'Grid B2 · L2' },
    { id: 'rec-2', title: 'Confirm slab edge elevation at curtain wall', dur: '0:28', time: 'Yesterday',
      status: 'responded', rfi: 'RFI-0425', respondedBy: 'Tom Hale', loc: 'Grid A1 · L3',
      response: 'Revised slab edge to EL +124\u2032-6\u2033. See SK-12 attached. Proceed with formwork.' },
    { id: 'rec-1', title: 'Sleeve sizes for mechanical risers', dur: '0:51', time: '2d ago',
      status: 'submitted', rfi: 'RFI-0421', ballInCourt: 'Tom Hale', loc: 'Riser 3' },
  ];

  const STATUS_META = {
    new:       { tone: 'neutral',  label: 'Not synced' },
    analyzing: { tone: 'amber',    label: 'Analyzing' },
    draft:     { tone: 'amber',    label: 'Draft RFI' },
    submitted: { tone: 'synced',   label: 'Submitted' },
    pending:   { tone: 'pending',  label: 'Awaiting response' },
    responded: { tone: 'answered', label: 'Responded' },
  };

  window.ObliApp = window.ObliApp || {};
  Object.assign(window.ObliApp, { PROJECT, TRANSCRIPT, RFI_FIELDS, RECORDINGS, STATUS_META });
})();
