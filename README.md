# Git Empty Root Reset

A PowerShell utility that replaces a GitHub repository's `main` branch history with a single empty root commit.

The generated commit has:

- An empty Git tree (zero tracked files).
- No parent commit.
- An empty commit message.
- A blank author name and email.
- A blank committer name and email.
- A predefined author and committer timestamp.

This script is designed for situations where you want to completely replace the existing Git history with a new, empty starting point.

## Features

- **Complete history replacement** — Replaces the remote `main` branch history using a force push.
- **Single root commit** — Creates exactly one commit without a parent.
- **Empty repository snapshot** — The commit references an empty Git tree.
- **Blank commit identity** — Uses empty author and committer names and email addresses.
- **Empty commit message** — Creates a commit without a subject or message body.
- **Fixed timestamp** — Sets both author and committer dates to January 1, 2027, at 00:00:00 WIB (UTC+7).
- **Automatic repository setup** — Clones the repository if the local working directory does not exist.
- **Commit verification** — Checks the commit structure, tree, dates, and remote synchronization.
- **Temporary file cleanup** — Removes temporary files after execution.

## Commit Configuration

The script uses the following predefined commit metadata:

| Property | Value |
|---|---|
| Target repository | `ONEdart/git-history-lab` |
| Target branch | `main` |
| Commit count | 1 |
| Commit type | Root commit |
| Parent commit | None |
| Git tree | Empty |
| Tracked files | 0 |
| Commit message | Empty |
| Author name | Empty |
| Author email | Empty |
| Committer name | Empty |
| Committer email | Empty |
| Author date | `2027-01-01T00:00:00+07:00` |
| Committer date | `2027-01-01T00:00:00+07:00` |

## Requirements

Before running the script, make sure you have:

- Windows operating system.
- Windows PowerShell 5.1 or later, or PowerShell 7+.
- Git installed and accessible through the system PATH.
- Permission to push changes to the target GitHub repository.
- A GitHub authentication method configured for Git operations.

## Repository Structure

A simple repository structure is sufficient:

```text
git-empty-root-reset/
├── README.md
├── LICENSE
└── reset-git-history.ps1
```

## Installation

Clone this repository:

```powershell
git clone https://github.com/ONEdart/git-empty-root-reset.git
```

Navigate to the project directory:

```powershell
cd git-empty-root-reset
```

## Configuration

Open `reset-git-history.ps1` and review the configuration section before execution.

### Target repository

```powershell
$RemoteUrl = "https://github.com/ONEdart/git-history-lab.git"
```

Change this URL if you want to target another repository.

### Target branch

```powershell
$NewBranch = "empty-history-reset"
```

This is the temporary local orphan branch used to prepare the new history. The final remote target is `main`.

### Commit timestamp

```powershell
$CommitDate = [DateTimeOffset]::new(
    2027,
    1,
    1,
    0,
    0,
    0,
    [TimeSpan]::FromHours(7)
)
```

The timestamp is configured as January 1, 2027, at midnight in Western Indonesian Time (WIB, UTC+7).

If you change the timestamp, also update the expected date:

```powershell
$ExpectedCommitDate = "2027-01-01T00:00:00+07:00"
```

## Usage

Save the complete script as:

```text
reset-git-history.ps1
```

Run it from PowerShell:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\reset-git-history.ps1"
```

Alternatively, from PowerShell 7:

```powershell
pwsh -NoProfile -File ".\reset-git-history.ps1"
```

**Important:** Run the script as a complete `.ps1` file. Do not paste and execute its multiline sections individually in the PowerShell console.

## How It Works

The script performs the following operations:

1. Checks whether the configured working directory exists.
2. Clones the target repository when necessary.
3. Validates the local Git repository.
4. Configures the `origin` remote.
5. Detaches from the current branch.
6. Removes an existing temporary local branch, if present.
7. Creates a new orphan branch.
8. Removes all tracked files from the working tree.
9. Creates an empty Git tree object.
10. Constructs a raw Git commit object with the specified metadata.
11. Writes the commit object into the Git object database.
12. Attaches the new commit to the orphan branch.
13. Verifies that the commit has no parent.
14. Verifies that the commit references an empty tree.
15. Verifies the author and committer timestamps.
16. Force-pushes the new history to the remote `main` branch.
17. Renames the local branch to `main`.
18. Fetches the remote branch and configures upstream tracking.
19. Verifies that the remote commit matches the generated commit.
20. Removes temporary files.

## Verification

After successful execution, inspect the resulting commit:

```powershell
git log -1 --format=fuller
```

Check the commit's parent information:

```powershell
git rev-list --parents -n 1 main
```

The output should contain only one commit hash, with no parent hash.

Check the commit tree:

```powershell
git ls-tree -r --name-only main
```

The command should produce no output because the tree is empty.

Check the author date:

```powershell
git show -s --format=%aI main
```

Check the committer date:

```powershell
git show -s --format=%cI main
```

Both dates should match:

```text
2027-01-01T00:00:00+07:00
```

Check remote synchronization:

```powershell
git fetch origin
git rev-parse main
git rev-parse origin/main
```

Both commit hashes should be identical.

## Expected Result

After successful execution, the remote `main` branch should contain:

```text
main
 |
 └── One empty root commit
      ├── No parent
      ├── Empty tree
      ├── Empty commit message
      ├── Blank author identity
      ├── Blank committer identity
      └── Fixed timestamp: 2027-01-01 00:00:00 +0700
```

The previous commit history will no longer be reachable through the updated `main` branch.

## Important Warnings

**This script performs destructive Git operations.**

The command below replaces the remote `main` branch history:

```powershell
git push --force origin "HEAD:refs/heads/main"
```

Before running the script:

- Make sure you have permission to rewrite the remote branch.
- Back up any history or files you may need later.
- Confirm that replacing the existing `main` history is intentional.
- Check whether branch protection rules prevent force pushes.
- Remember that collaborators may need to synchronize or reclone their local repositories.

A force push does not guarantee that old commits are immediately erased from GitHub's storage, forks, clones, caches, or other references.

The script also uses `git switch --detach --discard-changes`, which can discard tracked local modifications in the working directory.

**Use this utility only on repositories where you understand and accept these consequences.**

## Limitations

- The script targets the remote `main` branch.
- The configured repository URL is hardcoded by default.
- The script is intended for Windows PowerShell environments.
- GitHub authentication must already be available.
- Remote branch protection may reject the force push.
- Replacing `main` does not guarantee permanent deletion of all previous Git objects.

## License

This project is distributed under the MIT License. See the `LICENSE` file for details.

## Disclaimer

This project is provided as-is, without warranty of any kind.

The author is not responsible for data loss, overwritten Git history, repository synchronization problems, or other consequences resulting from the use of this script.

Always review the script and understand its operations before execution.
