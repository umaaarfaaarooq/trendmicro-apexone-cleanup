# Trend Micro Leftover Removal (Apex One / Endpoint Basecamp)

A Windows batch script that force-closes Trend Micro processes and removes the
services, registry entries and folders left behind by a **Trend Micro Apex One
Security Agent** (including the **Endpoint Basecamp** / Vision One component)
that can no longer be uninstalled the normal way.

> ⚠️ **Read the warnings before you run this.** This is a cleanup tool for a
> broken or orphaned agent, not a way to defeat an active security product. See
> [When NOT to use this](#when-not-to-use-this).

---

## The problem

A paid Trend Micro subscription was cancelled, and afterwards the product could
no longer be uninstalled through Windows "Add or remove programs":

- The entry in **Programs and Features** had the `NoRemove` flag set, so Windows
  offered no uninstall button for it.
- The uninstall command it stored (`msiexec /x {GUID}`) pointed at an MSI
  installer that Windows no longer had registered, so even running it manually
  failed.
- Apex One agents normally also require an **administrator uninstall password**
  (set in the Trend Micro management console) to remove. Without access to that
  console, the supported uninstall path was closed.

The result: the agent was stuck on the machine with no clean way to remove it.

## What was actually installed

Investigation of the registry, services, processes and `Program Files` turned up:

| Item | Detail |
|------|--------|
| **Product** | Trend Micro Apex One Security Agent 14.0.x |
| **Component** | Trend Micro Endpoint Basecamp (connects to the Vision One cloud console) |
| **Service** | "Trend Micro Telemetry Service" (`AOTAgentSvc`) — orphaned, pointing at a missing executable |
| **Service** | "Trend Micro Endpoint Basecamp" (`EndpointBasecamp.exe /service`) |
| **Uninstall entry** | `HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{1841AFE1-4BA7-44D4-8700-6ACF860A8ED1}` (flagged `NoRemove`) |
| **Folders** | `C:\Program Files (x86)\Trend Micro\` (Security Agent, Endpoint Basecamp, SupportConnector), `C:\ProgramData\Trend Micro\` |
| **Registry keys** | `HKLM\SOFTWARE\TrendMicro`, `HKLM\SOFTWARE\WOW6432Node\TrendMicro` |

Note that **Apex One is a business/enterprise product**, not the consumer
"Maximum Security" line. On a company-managed device it is pushed and controlled
by the organisation's IT, which is an important caveat (below).

## Why this script exists

The supported removal options all require something that wasn't available:

- The **administrator uninstall password** — held by the management console.
- The **Vision One / Apex One console** itself, to push a remote uninstall.
- Trend Micro's official **admin cleanup / uninstall tool**, which also needs
  that admin access.

With none of those available and the product already partly broken (orphaned
service, dead MSI reference), a manual cleanup was the remaining route. This
script packages that cleanup, with a backup taken before every deletion so it
can be reversed.

## What the script does

In order:

1. **Checks it is running as administrator**, and stops with a message if not.
2. **Closes the Trend Micro processes** (`EndpointBasecamp.exe` and the related
   Apex One executables) with `taskkill /f /t`.
3. **Backs up and removes the services** (telemetry, Endpoint Basecamp, and the
   Apex One scan/listen services).
4. **Backs up and removes the registry keys** — the `NoRemove` uninstall entry
   and both `TrendMicro` software keys.
5. **Deletes the folders** under `Program Files`, `Program Files (x86)` and
   `ProgramData`.
6. **Verifies** and prints whether each item is now gone.

Every registry key is exported to a timestamped folder in
`%USERPROFILE%\Documents\TrendMicro-backup-<date>\` **before** it is deleted.
Double-clicking an exported `.reg` file restores that key.

## Usage

1. Download `remove-trendmicro.bat`.
2. **Right-click it → Run as administrator.**
3. Read the verification output at the end. Anything still marked
   `STILL PRESENT` means a live, self-protecting agent is blocking removal — see
   below.

## When NOT to use this

- **On a company-managed / work device.** If the machine is enrolled in your
  employer's device management (Intune, SCCM, a domain, etc.), the Trend Micro
  agent almost certainly belongs to the company and is reported back to their
  security console. Removing it may breach IT policy, trigger a "device
  unprotected" alert, and the agent is likely to be **reinstalled
  automatically**. Ask your IT team to remove it from their side instead.
- **Against a live, tamper-protected agent.** Trend Micro agents protect their
  own files and processes. If self-protection is on, `taskkill` is ignored and
  the processes restart; the script will report items as `STILL PRESENT`. This
  tool does **not** attempt to disable tamper protection, and you should not try
  to defeat a security control you don't own.

## Limitations

- Does not disable tamper protection (by design).
- The process and service names cover common Apex One / Basecamp installs; a
  different Trend Micro product may use other names.
- The uninstall-entry GUID is specific to this Apex One version; other versions
  will have a different GUID.

## Reversing it

The backups in `Documents\TrendMicro-backup-<date>\` restore the registry side.
The deleted program files are **not** backed up — reinstalling the agent (via
your IT console) is the way to get those back.

## Disclaimer

Provided as-is, with no warranty. Editing services, the registry and system
folders can affect your system. You are responsible for understanding what it
does and for having a working backup. Do not use it to remove security software
you are not authorised to remove.
