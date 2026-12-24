# Review a changed payment in 15 minutes

Use the release’s `release-claims.json`. Open the repository at its
`sourceCommit` and follow the relative links from that revision of this guide.
Record the commit with your review.

## Minutes 0–5 — establish the host rule

Find DefaultFields in [the test host](../tests/AsiBackbone.AspNetCore.Tests/CapabilityGrants/SignedCapabilityGrantTestHost.cs).
The example binds order-42 and amount 100.00. Trace those fields through
[form binding](../src/AsiBackbone.AspNetCore/CapabilityGrants/FormFieldCapabilityGrantRequestBindingProvider.cs)
and [grant validation](../src/AsiBackbone.AspNetCore/CapabilityGrants/SignedCapabilityGrantEndpointValidator.cs).
Check that the host executes the same values it validated.

## Minutes 5–10 — challenge the grant

In [the validator tests](../tests/AsiBackbone.AspNetCore.Tests/CapabilityGrants/SignedCapabilityGrantEndpointValidatorTests.cs)
compare SingleUseGrantSurvivesAcknowledgmentChallengeAndIsConsumedOnRetry
with ChangedAmountInvalidatesGrant. Keep order-42 and change only the amount
to 101.00. Expect denial with ResourceMismatch. To verify the original amount,
locate the host’s retained approval record linked to the original binding.

## Minutes 10–15 — inspect the receipt

Read [the receipt examples](../tests/AsiBackbone.Core.Tests/Audit/DecisionReceiptMutationTests.cs).
Expect the initial event to retain AcknowledgmentRequired, approval.required
and pending after the retry succeeds. Compare approval.missing with
approval.expired using only the outcome and reason code. The host supplies
these example codes. Check which fields survive the deployment’s retention rules.

Run the tests listed in the claims file and record observed results and any
discrepancies. The generated file indexes test definitions. Review status and
execution results require separate evidence.
