// ui_kits/web/RfiTable.jsx — main RFI log view
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const { Button, Badge, Avatar, Icon, Input } = O;

  function Stat({ label, value, tone }) {
    const colors = { open: 'var(--red-500)', pending: 'var(--yellow-500)', answered: 'var(--green-500)', synced: 'var(--blue-500)' };
    return (
      <div style={{ flex: 1, padding: '14px 16px', background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)', display: 'flex', flexDirection: 'column', gap: 6 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 7 }}>
          <span style={{ width: 8, height: 8, borderRadius: '50%', background: colors[tone] }} />
          <span className="obli-label">{label}</span>
        </div>
        <div style={{ fontSize: 30, fontWeight: 800, letterSpacing: '-0.03em', lineHeight: 1 }}>{value}</div>
      </div>
    );
  }

  function FilterTab({ label, count, active, onClick }) {
    return (
      <button onClick={onClick} className="obli-tab" style={{
        background: 'transparent', border: 'none', cursor: 'pointer', padding: '8px 2px',
        display: 'flex', alignItems: 'center', gap: 7, fontSize: 14, fontWeight: 600,
        color: active ? 'var(--text)' : 'var(--text-muted)',
        borderBottom: active ? '2px solid var(--amber-500)' : '2px solid transparent', marginBottom: -1,
      }}>
        {label}
        <span className="obli-mono" style={{ fontSize: 11, color: active ? 'var(--amber-700)' : 'var(--text-muted)', background: active ? 'var(--amber-50)' : 'var(--surface-2)', padding: '1px 7px', borderRadius: 999 }}>{count}</span>
      </button>
    );
  }

  function Row({ r, selected, onClick }) {
    const prColors = { High: 'var(--red-500)', Med: 'var(--yellow-600)', Low: 'var(--n-400)' };
    return (
      <tr onClick={onClick} style={{ cursor: 'pointer', background: selected ? 'var(--amber-50)' : 'transparent', borderBottom: '1px solid var(--border)' }}>
        <td style={{ padding: '13px 14px' }}><Badge tone={r.tone} dot>{r.status}</Badge></td>
        <td style={{ padding: '13px 10px' }}><span className="obli-mono" style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--text-secondary)', whiteSpace: 'nowrap' }}>{r.id}</span></td>
        <td style={{ padding: '13px 10px', maxWidth: 320 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            {r.voice && <Icon name="mic" size={14} color="var(--amber-600)" />}
            <span style={{ fontSize: 14, fontWeight: 500, color: 'var(--text)', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{r.subject}</span>
          </div>
        </td>
        <td style={{ padding: '13px 10px' }}><span className="obli-mono" style={{ fontSize: 12, color: 'var(--text-secondary)', whiteSpace: 'nowrap' }}>{r.loc}</span></td>
        <td style={{ padding: '13px 10px' }}><span className="obli-mono" style={{ fontSize: 12, color: 'var(--text-secondary)', whiteSpace: 'nowrap' }}>{r.spec}</span></td>
        <td style={{ padding: '13px 10px' }}>
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 7, whiteSpace: 'nowrap' }}>
            <Avatar name={r.assignee} size={24} /><span style={{ fontSize: 13, color: 'var(--text-secondary)' }}>{r.assignee}</span>
          </span>
        </td>
        <td style={{ padding: '13px 10px' }}>
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 6, fontSize: 12.5, fontWeight: 600, color: prColors[r.priority] }}>
            <span style={{ width: 6, height: 6, borderRadius: '50%', background: prColors[r.priority] }} />{r.priority}
          </span>
        </td>
        <td style={{ padding: '13px 14px 13px 10px', textAlign: 'right' }}><span className="obli-mono" style={{ fontSize: 12, color: 'var(--text-muted)' }}>{r.due}</span></td>
      </tr>
    );
  }

  function RfiTable({ rows, selectedId, onSelect }) {
    const [tab, setTab] = React.useState('All');
    const counts = {
      All: rows.length,
      Open: rows.filter((r) => r.tone === 'open').length,
      Pending: rows.filter((r) => r.tone === 'pending').length,
      Closed: rows.filter((r) => r.tone === 'answered').length,
    };
    const filtered = tab === 'All' ? rows
      : tab === 'Open' ? rows.filter((r) => r.tone === 'open')
      : tab === 'Pending' ? rows.filter((r) => r.tone === 'pending')
      : rows.filter((r) => r.tone === 'answered');

    const Th = ({ children, style }) => (
      <th style={{ textAlign: 'left', padding: '0 10px 10px', position: 'sticky', top: 0, background: 'var(--bg)', ...style }}>
        <span className="obli-label">{children}</span>
      </th>
    );

    return (
      <div style={{ flex: 1, display: 'flex', flexDirection: 'column', minWidth: 0, height: '100%' }}>
        {/* topbar */}
        <div style={{ padding: '18px 28px 0', display: 'flex', alignItems: 'center', gap: 16 }}>
          <div>
            <h1 style={{ fontSize: 24, fontWeight: 800, letterSpacing: '-0.025em' }}>RFIs</h1>
            <div className="obli-mono" style={{ fontSize: 12, color: 'var(--text-muted)', marginTop: 2 }}>Mercer Tower · 9 active</div>
          </div>
          <div style={{ marginLeft: 'auto', width: 280 }}>
            <Input placeholder="Search RFIs, specs, grids…" iconLeft={<Icon name="search" size={16} />} size="sm" />
          </div>
          <Button variant="dark" iconLeft={<Icon name="sync" size={16} />}>Sync</Button>
          <Button variant="primary" iconLeft={<Icon name="mic" size={16} />}>New from voice</Button>
        </div>

        {/* stats */}
        <div style={{ display: 'flex', gap: 12, padding: '18px 28px 0' }}>
          <Stat label="Open" value="3" tone="open" />
          <Stat label="In review" value="2" tone="pending" />
          <Stat label="Closed (wk)" value="2" tone="answered" />
          <Stat label="Synced" value="9/9" tone="synced" />
        </div>

        {/* tabs */}
        <div style={{ display: 'flex', gap: 22, padding: '16px 28px 0', borderBottom: '1px solid var(--border)' }}>
          {['All', 'Open', 'Pending', 'Closed'].map((t) => (
            <FilterTab key={t} label={t} count={counts[t]} active={tab === t} onClick={() => setTab(t)} />
          ))}
        </div>

        {/* table */}
        <div style={{ flex: 1, overflow: 'auto', padding: '0 28px 28px' }}>
          <table style={{ width: '100%', borderCollapse: 'collapse', marginTop: 6 }}>
            <thead>
              <tr>
                <Th style={{ paddingLeft: 14 }}>Status</Th><Th>RFI</Th><Th>Subject</Th>
                <Th>Grid</Th><Th>Spec</Th><Th>Assignee</Th><Th>Priority</Th>
                <Th style={{ textAlign: 'right', paddingRight: 14 }}>Due</Th>
              </tr>
            </thead>
            <tbody>
              {filtered.map((r) => <Row key={r.id} r={r} selected={selectedId === r.id} onClick={() => onSelect(r)} />)}
            </tbody>
          </table>
        </div>
      </div>
    );
  }

  window.ObliWeb = window.ObliWeb || {};
  window.ObliWeb.RfiTable = RfiTable;
})();
