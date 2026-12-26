# Review output

Begin with the target, surface, appearance, version, test environment, evidence date and scope. Lead with risks to the core task. Keep design findings separate from the release decision. For design work alone omit the release decision.

## Evidence

Identify each result as verified, issue, unknown or inapplicable. Name the source of the evidence. Prefer a file and key or line, screenshot region, device observation or build validation message. Distinguish user reports from tests you ran. Cite the policy URL and section when a requirement applies. State when you could not check current policy.

## Accessibility results

Report **Largest Dynamic Type sizes** and **VoiceOver labels** separately for each target. Use the [accessibility protocol](accessibility.md). Record the tested size range, device or window and content state. For a control, record its visible title, accessible name, role, value and what VoiceOver actually announced if observed. Scope each verdict to the available evidence. A verified label in an accessibility tree can coexist with unknown spoken behavior. For missing evidence, give a reproducible next test.

## Sample findings

These are separate fictional cases. Replace them with observations from the target project.

| Status | Evidence and impact | Basis | Fix and retest |
| --- | --- | --- | --- |
| Issue | The checkout image at the largest text size shows only the first two digits of the total. A buyer cannot confirm the amount. | [HIG accessibility guidance](https://developer.apple.com/design/human-interface-guidelines/accessibility) | Stack the actions. Allow the amount to wrap. Reopen checkout with the same size and inspect the spoken value with VoiceOver. |
| Unknown | Screenshots show an icon for Reset. They cannot establish whether it has an accessible name. | [HIG accessibility guidance](https://developer.apple.com/design/human-interface-guidelines/accessibility) | Inspect the accessibility tree and activate the button with VoiceOver. |
| Issue | The signed entitlement dictionary for a Mac App Store build lacks the App Sandbox entitlement. | [App Review 2.4.5(i)](https://developer.apple.com/app-store/review/guidelines/#hardware-compatibility) | Enable App Sandbox and scope capabilities. Inspect the signed export again and test file access. |

## Decision

* **Hold** when a confirmed requirement fails or a core task breaks. Identify the evidence for each failure.
* **Incomplete** when there is no confirmed blocker but applicable checks, current rules or runtime evidence remain unknown.
* **Ready for human submission review** only after every applicable check is verified. Apple determines acceptance.

End with unanswered questions, missing evidence and the smallest next action. Never infer approval from an empty list of automated findings.
