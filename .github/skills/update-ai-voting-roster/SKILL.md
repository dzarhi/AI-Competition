---
name: update-ai-voting-roster
description: Sync AI Competition presenter names from the SharePoint registration list to Supabase and the voting site. Use when asked to update or refresh the voting roster from SharePoint or Share Drive.
---

# Update the AI voting roster

Sync the registration list to the voting app's Supabase `public.presenters` table. The voting page loads presenter names from the `list_presenters` RPC, so editing `voting.html` is normally unnecessary.

## Source and destination

- SharePoint site: `https://intel.sharepoint.com/sites/f28td2lamarea`
- Registration list: `AI Competition Registrations`
- List URL: `https://intel.sharepoint.com/sites/f28td2lamarea/Lists/AI%20Competition%20Registrations/AllItems.aspx`
- Site ID: `intel.sharepoint.com,70874d9c-2d6f-4a66-889b-8abcdc0cd751,7be7f8c8-4809-41dc-af1b-f7403e9c3179`
- List ID: `60beb716-db20-472e-9e5e-912a0b3c9313`
- Supabase project: `ialphxylbjouynilanqu`
- Seed file: `supabase/schema.sql`
- Item-to-presenter ID map: `.github/skills/update-ai-voting-roster/sharepoint-item-map.json`

## Procedure

1. Read the registration list with the Microsoft Graph SharePoint list-items tool. Request only the `Title` field and up to 100 items. If the site or list ID no longer resolves, look it up by the exact site/list names; do not switch to a similarly named list.
2. Trim leading and trailing whitespace from each title while preserving its spelling and capitalization. Stop and ask the user if a title is blank, if names are duplicated case-insensitively, or if the list response may be truncated.
3. Use the SharePoint item ID map to preserve each presenter's existing `project-NN` ID. For an unmapped item, assign the next unused ID and append it after the current maximum `sort_order`. Update the map when adding IDs.
4. If a mapped item disappears, or if an existing presenter cannot be matched confidently, ask before deactivating, replacing, or reassigning it. Never delete presenter rows: votes reference their IDs. Keep existing IDs so votes remain attached after a display-name correction.
5. Show a concise preview of added, renamed, and unchanged presenters. The user asking to sync the live roster authorizes updating these names for the public voting page; still ask about ambiguous spellings or removals.
6. Update the presenter seed rows in `supabase/schema.sql` and prepare an idempotent upsert for `public.presenters`:

   ```sql
   insert into public.presenters (id, name, sort_order) values
     ('project-01', 'Presenter name', 1)
   on conflict (id) do update
   set name = excluded.name,
       sort_order = excluded.sort_order,
       active = true;
   ```

   Include every confirmed list item in the actual statement. Escape apostrophes in names by doubling them. Do not change votes, judge access, or results access.
7. Run the upsert in the authenticated Supabase SQL Editor for the project above. If the user is not signed in, leave the live database untouched and provide the SQL for them to run. Never request or include access codes, passwords, API keys, or service-role credentials.
8. Verify the active presenter count and compare the returned `list_presenters` names/order with the confirmed SharePoint titles. Do not retrieve or display vote data as part of this sync.
9. When the user asks to sync or publish the live voting site, complete all of the following:
   - Update `supabase/schema.sql` and, for any new SharePoint items, `.github/skills/update-ai-voting-roster/sharepoint-item-map.json`.
   - Preview and verify the roster before changing Git.
   - Commit only the roster seed and ID-map changes, unless the user explicitly asks to update this skill itself. Do not stage unrelated worktree files.
   - Push the commit to `main`. Confirm the remote commit hash before reporting success.
   - The Supabase upsert makes the live roster available immediately; GitHub Pages deployment does not require changing `voting.html`.

## Safety and scope

- Retrieve only `Title`; do not fetch emails, employee IDs, or other registration fields.
- Names are shown on the public voting page. Sync them only when the user explicitly requests a roster update.
- Never put private codes or credentials in SQL files, the skill, or Git.
- Do not delete rows or modify votes. Deactivation requires explicit confirmation because it hides a presenter and their results.
