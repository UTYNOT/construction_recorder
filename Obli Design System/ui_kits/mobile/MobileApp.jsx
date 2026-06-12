// ui_kits/mobile/MobileApp.jsx — Obli field app shell + flow
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const { Login, RecordTab, Recording, RecordsTab, ReviewRFI, RfiStatus, TabBar, RECORDINGS, PROJECT } = window.ObliApp;

  const NEW_REC = {
    id: 'rec-new', title: 'Rebar conflict at north stair landing — Grid C4',
    dur: '0:37', time: 'Just now', status: 'new', loc: 'Grid C4 · L2',
  };

  function MobileApp() {
    const [loggedIn, setLoggedIn] = React.useState(false);
    const [tab, setTab] = React.useState('record');
    const [view, setView] = React.useState('record'); // record | records | recording | review | status
    const [records, setRecords] = React.useState(RECORDINGS);
    const [newRec, setNewRec] = React.useState(null);
    const [active, setActive] = React.useState(null);
    const [justSubmitted, setJustSubmitted] = React.useState(false);
    const [dur, setDur] = React.useState('0:37');

    const goTab = (t) => { setTab(t); setView(t); };

    const onStop = (d) => {
      const rec = { ...NEW_REC, dur: d || '0:37' };
      setDur(rec.dur);
      setNewRec(rec);
      setRecords((cur) => [rec, ...cur.filter((r) => r.id !== rec.id)]);
      setView('record'); setTab('record');
    };

    const openRecord = (rec) => {
      setActive(rec);
      if (rec.status === 'new') { setDur(rec.dur); setView('review'); }
      else { setJustSubmitted(false); setView('status'); }
    };

    const submit = () => {
      const submittedRec = { ...(newRec || NEW_REC), status: 'pending', rfi: 'RFI-0429', ballInCourt: 'Elena Voss', time: 'Just now' };
      setRecords((cur) => cur.map((r) => (r.id === submittedRec.id ? submittedRec : r)));
      setActive(submittedRec);
      setNewRec(null);
      setJustSubmitted(true);
      setView('status');
    };

    if (!loggedIn) {
      return (
        <window.IOSDevice>
          <Login onSignIn={() => { setLoggedIn(true); setView('record'); setTab('record'); }} />
        </window.IOSDevice>
      );
    }

    const showTabs = view === 'record' || view === 'records';

    return (
      <window.IOSDevice>
        <div style={{ position: 'relative', height: '100%', display: 'flex', flexDirection: 'column' }}>
          <div style={{ flex: 1, minHeight: 0, position: 'relative' }}>
            {view === 'record' && <RecordTab project={PROJECT} onStart={() => setView('recording')} lastSaved={newRec} onReview={() => { setActive(newRec); setDur(newRec.dur); setView('review'); }} />}
            {view === 'records' && <RecordsTab records={records} onOpen={openRecord} />}
            {view === 'recording' && <Recording onStop={onStop} onCancel={() => { setView('record'); setTab('record'); }} />}
            {view === 'review' && <ReviewRFI dur={dur} onBack={() => { setView('records'); setTab('records'); }} onSubmit={submit} />}
            {view === 'status' && <RfiStatus rec={active} justSubmitted={justSubmitted} onBack={() => { setView('records'); setTab('records'); setJustSubmitted(false); }} />}
          </div>
          {showTabs && <TabBar tab={tab} onTab={goTab} />}
        </div>
      </window.IOSDevice>
    );
  }

  window.ObliApp.App = MobileApp;
})();
