# Future release checklist

Do not publish or dispatch GitHub builds before the project owner approves the specific action.

- Review the exact source diff, licence inventory and source availability for each redistributed binary. Keep upstream notices. Resolve trademark and firmware redistribution questions.
- Run the workflow on reviewed source. A manual workflow dispatch becomes available only after the workflow exists on the default branch. A pull request can run static checks without publishing an ISO.
- Record build log, SHA-256, tool and package versions and the VM results against one exact image. Independently rebuild and compare before claiming reproducibility. Investigate anything that fails before promoting Stable or Beta.
- Review current Actions storage and retention before selecting ISO upload. A GitHub Release takes files under 2 GiB apiece; use approved separate hosting or split into smaller verified parts with assembly instructions. No official distribution endpoint is configured.
- Prepare release notes, documented test coverage and known issues. A signed upstream download does not make the remastered image an independently signed Ferrivex download.
