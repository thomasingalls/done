import { useState } from 'react';
import { exportFilename } from '../crdt/export';
import type { AdmittedWorkspace } from '../crdt/admittedWorkspace';

export function WorkspaceExport({
  workspace,
}: {
  workspace: Pick<AdmittedWorkspace, 'exportArchive'>;
}) {
  const [exportError, setExportError] = useState('');
  const download = () => {
    try {
      const bytes = workspace.exportArchive();
      const url = URL.createObjectURL(new Blob([bytes as BlobPart], { type: 'application/zip' }));
      const link = document.createElement('a');
      link.href = url;
      link.download = exportFilename();
      link.click();
      window.setTimeout(() => URL.revokeObjectURL(url), 0);
      bytes.fill(0);
      setExportError('');
    } catch {
      setExportError('The export could not be created. Reopen the workspace and try again.');
    }
  };
  return (
    <>
      <button className="menu-button" onClick={download}>
        Export markdown
      </button>
      {exportError && (
        <p role="alert" className="menu-note">
          {exportError}
        </p>
      )}
    </>
  );
}
