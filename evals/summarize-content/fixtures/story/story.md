# US: Show the reason a tender was archived in the tenders API

## Context

This user story is part of the "Pipeline clarity" epic. As a reminder, the goal of the epic is to make the tender pipeline easier to understand for everyone who touches it, from bid managers to the sales team to the people who build reports on top of our data. Today, when a tender leaves the active pipeline, users see that it has been archived but they have no idea why. Was it lost? Was it abandoned because the deadline was too short? Was it a duplicate of another tender? Was it archived automatically because nobody moved it for 90 days? The epic exists because customers keep asking us these questions in support tickets and during quarterly reviews, and because our own customer success team spends time digging through activity logs to answer them. The epic covers several stories: adding an archive reason picker in the UI, showing the reason in the tender detail page, adding filters on the pipeline view, and exposing the reason in the API so customers who sync tenders into their own CRM or BI tools get the same information. This story is the API part. As described in the epic, the main goal is to make the pipeline easier to understand, and the archive reason is the single most requested piece of information according to the support tickets we reviewed when writing the epic. The epic also mentions that we want the reason to be consistent everywhere it appears, so that the UI, the API and reports all use the same list of values. Customers who use the API are mostly larger accounts with their own data team, and they told us they currently have to guess the reason from the last status change, which is unreliable. Once this is done, the epic will be close to complete, since the UI picker and the detail page are already shipped.

## What we want

As an API user, I want to know why a tender was archived so that my CRM shows the same information as the app.

The `GET /v2/tenders/{id}` endpoint should return a new `archive` object when the tender is archived, and it should be `null` when the tender is not archived. Of course the reason must use the same values as the UI picker (`lost`, `no_go`, `duplicate`, `auto_inactive`, `other`), and if the reason is `other` we should also return the free-text comment the user typed, otherwise the comment is omitted. We also need the date of archiving in ISO 8601 and the id of the user who archived it, which is `null` for automatic archiving. The list endpoint `GET /v2/tenders` should accept a filter `archive_reason` and it should reject unknown values with a 400.

Example response:

```json
{
  "id": "tnd_8f2k1",
  "title": "Cleaning services for municipal buildings",
  "status": "archived",
  "archive": {
    "reason": "other",
    "comment": "Client merged the lot with another tender",
    "archived_at": "2026-10-14T09:32:00Z",
    "archived_by": "usr_31ab"
  }
}
```

## Notes

Important: the existing CSV export must not change. Some customers parse it with fixed column positions, so no new column, no reordering, nothing. The archive reason will be added to the export in a separate story with a versioned export format.
