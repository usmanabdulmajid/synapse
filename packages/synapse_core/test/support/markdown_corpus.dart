final class CorpusBody {
  const CorpusBody(this.label, this.origin, this.body);

  final String label;

  final String origin;

  final String body;
}

const List<CorpusBody> corpusBodies = [
  CorpusBody(
    'sample:demo-coffee',
    'app/lib/data/sample_notes.dart',
    'Espresso tastes sour when the water is too cold and bitter when it is too hot.\n\nI settled on 93 degrees for the dark roast and 95 for the light one. The grinder setting matters more than the temperature, though — two clicks finer fixed the sourness that the temperature never did.',
  ),
  CorpusBody(
    'sample:demo-tea',
    'app/lib/data/sample_notes.dart',
    'Green tea is best at about 80 degrees. Boiling water on a green tea makes it bitter and grassy.\n\nBlack tea wants the water right off the boil, around 95 to 100. Oolong sits in between at roughly 85.',
  ),
  CorpusBody(
    'sample:demo-espresso',
    'app/lib/data/sample_notes.dart',
    'Aim for a 1:2 ratio in about 28 seconds. If it runs faster than 25 seconds the grind is too coarse and the shot will taste thin.\n\nThe scale was worth more than the pressure gauge. Weighing the output removed all the guesswork.',
  ),
  CorpusBody(
    'sample:demo-move-in',
    'app/lib/data/sample_notes.dart',
    'Front door code is 4417. The spare key is under the third flowerpot on the left, behind the lavender.\n\nThe water shut-off valve is in the cupboard under the kitchen sink, behind the cleaning bottles. The fuse box is in the hallway, and the label for the kitchen circuit is the one that has fallen off.',
  ),
  CorpusBody(
    'sample:demo-bike',
    'app/lib/data/sample_notes.dart',
    'Replace the chain at around two thousand kilometres, or sooner if a ruler shows more than half a percent of stretch.\n\nThe rear brake pads wear roughly twice as fast as the front. Check them every couple of months rather than waiting for the noise.\n\nTyre pressure: 65 psi on the road tyres, 30 on the gravel ones. The gravel tyres lose about 5 psi a week, so they need checking before every ride rather than every month.',
  ),
  CorpusBody(
    'sample:demo-standup',
    'app/lib/data/sample_notes.dart',
    'Blocked on the staging database — the migration has not run yet, so the integration tests fail locally.\n\nPairing with Sam on Thursday to look at the retry logic in the upload queue.',
  ),
  CorpusBody(
    'sample:demo-reading',
    'app/lib/data/sample_notes.dart',
    'Half-finished: the one about the history of measurement. The chapter on the metre was better than the chapter on time.\n\nWant to read: something on how databases handle concurrent writes, because the retry bug at work keeps coming back to that.',
  ),
  CorpusBody(
    'app/test/note_markdown_test.dart:27 (markdownBody)',
    'app/test/note_markdown_test.dart',
    '\n# Shopping\n\n- milk\n- *eggs*\n- **bread**\n\nUse \\* to escape a marker.\n',
  ),
  CorpusBody(
    'app/test/notes_markdown_storage_test.dart:31 (markdownBody)',
    'app/test/notes_markdown_storage_test.dart',
    '\n# Shopping\n\n- milk\n- *eggs*\n- **bread**\n\nThe list above is a plan, not a *rendering*.\n\nUse \\* to escape a marker, and `*` to quote one.\n',
  ),
  CorpusBody(
    'app/test/note_markdown_test.dart:38 (plainBody)',
    'app/test/note_markdown_test.dart',
    'Buy a descaler for the espresso machine on Saturday.',
  ),
  CorpusBody(
    'app/test/answer_retrieval_regression_test.dart:69 (pricingBody)',
    'app/test/answer_retrieval_regression_test.dart',
    'Met with Sarah about the new pricing tiers.\n\nWe agreed to launch the pro plan at 20 dollars a month and keep the free tier.\n\nShe will send the updated deck by Friday.',
  ),
  CorpusBody(
    'app/test/tag_searchability_test.dart:41 (probeBody)',
    'app/test/tag_searchability_test.dart',
    'The espresso machine needs a descaler. The descaler lives in the cupboard under the sink, and the machine is descaled every second month.',
  ),
  CorpusBody(
    'app/test/notes_card_actions_test.dart:27 (noteBody)',
    'app/test/notes_card_actions_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/ask_accessibility_test.dart:77',
    'app/test/ask_accessibility_test.dart',
    'Front door code is 4417. The spare key is under the third flowerpot on the left, behind the lavender.',
  ),
  CorpusBody(
    'app/test/ask_question_test.dart:106',
    'app/test/ask_question_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/ask_question_test.dart:321',
    'app/test/ask_question_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/ask_question_test.dart:330',
    'app/test/ask_question_test.dart',
    'Buy tomatoes and bread on Saturday morning.',
  ),
  CorpusBody(
    'app/test/ask_route_test.dart:71',
    'app/test/ask_route_test.dart',
    'Front door code is 4417. The spare key is under the third flowerpot on the left, behind the lavender.',
  ),
  CorpusBody(
    'app/test/ask_screen_test.dart:72',
    'app/test/ask_screen_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/ask_states_test.dart:120',
    'app/test/ask_states_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/ask_streaming_test.dart:62',
    'app/test/ask_streaming_test.dart',
    'Front door code is 4417. The spare key is under the third flowerpot on the left, behind the lavender.',
  ),
  CorpusBody(
    'app/test/attachment_citation_test.dart:77',
    'app/test/attachment_citation_test.dart',
    'Keys are on the hook by the door.',
  ),
  CorpusBody(
    'app/test/attachment_migration_test.dart:266',
    'app/test/attachment_migration_test.dart',
    'A second edit, after the upgrade.',
  ),
  CorpusBody(
    'app/test/attachment_permission_test.dart:166',
    'app/test/attachment_permission_test.dart',
    'The body.',
  ),
  CorpusBody(
    'app/test/attachment_permission_test.dart:213',
    'app/test/attachment_permission_test.dart',
    'The body is still here.',
  ),
  CorpusBody(
    'app/test/attachment_platform_limit_test.dart:34',
    'app/test/attachment_platform_limit_test.dart',
    'The kettle is on the counter.',
  ),
  CorpusBody(
    'app/test/attachment_screen_test.dart:229',
    'app/test/attachment_screen_test.dart',
    'The body is still here.',
  ),
  CorpusBody(
    'app/test/attachment_screen_test.dart:279',
    'app/test/attachment_screen_test.dart',
    'A note with an attachment.',
  ),
  CorpusBody(
    'app/test/attachment_screen_test.dart:413',
    'app/test/attachment_screen_test.dart',
    'I should buy descaler for the espresso machine.',
  ),
  CorpusBody(
    'app/test/back_button_test.dart:71',
    'app/test/back_button_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/deep_link_test.dart:34',
    'app/test/deep_link_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/demo_startup_test.dart:69',
    'app/test/demo_startup_test.dart',
    'A note I wrote myself.',
  ),
  CorpusBody(
    'app/test/library_screen_test.dart:104',
    'app/test/library_screen_test.dart',
    'The espresso machine needs a descaler every second month.',
  ),
  CorpusBody(
    'app/test/library_screen_test.dart:110',
    'app/test/library_screen_test.dart',
    'The kettle also needs a descaler when the scale builds up.',
  ),
  CorpusBody(
    'app/test/note_editor_leave_test.dart:85',
    'app/test/note_editor_leave_test.dart',
    'The original body.',
  ),
  CorpusBody(
    'app/test/note_editor_leave_test.dart:158',
    'app/test/note_editor_leave_test.dart',
    'The original body.',
  ),
  CorpusBody(
    'app/test/note_markdown_test.dart:340',
    'app/test/note_markdown_test.dart',
    'A footnote marker \\* and a literal \\# hash.',
  ),
  CorpusBody(
    'app/test/note_markdown_test.dart:373',
    'app/test/note_markdown_test.dart',
    'The bold marker is `**like this**` in markdown.',
  ),
  CorpusBody(
    'app/test/note_markdown_test.dart:437',
    'app/test/note_markdown_test.dart',
    '*eggs* and **bread**',
  ),
  CorpusBody(
    'app/test/note_share_test.dart:20',
    'app/test/note_share_test.dart',
    'The code is 4417.',
  ),
  CorpusBody(
    'app/test/note_share_test.dart:31',
    'app/test/note_share_test.dart',
    'The code is 4417.',
  ),
  CorpusBody(
    'app/test/note_share_test.dart:34',
    'app/test/note_share_test.dart',
    '   ',
  ),
  CorpusBody(
    'app/test/note_share_test.dart:35',
    'app/test/note_share_test.dart',
    '',
  ),
  CorpusBody(
    'app/test/note_share_test.dart:44',
    'app/test/note_share_test.dart',
    '\n\nThe code is 4417.\n',
  ),
  CorpusBody(
    'app/test/note_share_test.dart:60',
    'app/test/note_share_test.dart',
    'The code is 4417.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:68',
    'app/test/notebook_transfer_test.dart',
    'The 2019 brick is still closed.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:78',
    'app/test/notebook_transfer_test.dart',
    'Unfiled, and has no tags.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:115',
    'app/test/notebook_transfer_test.dart',
    'See the photograph.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:170',
    'app/test/notebook_transfer_test.dart',
    'What I wrote.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:185',
    'app/test/notebook_transfer_test.dart',
    'What I wrote.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:191',
    'app/test/notebook_transfer_test.dart',
    'Something new.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:258',
    'app/test/notebook_transfer_test.dart',
    'What I wrote.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:274',
    'app/test/notebook_transfer_test.dart',
    'What they wrote.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:281',
    'app/test/notebook_transfer_test.dart',
    'Brand new.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:327',
    'app/test/notebook_transfer_test.dart',
    'What I wrote.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:342',
    'app/test/notebook_transfer_test.dart',
    'What they wrote.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:376',
    'app/test/notebook_transfer_test.dart',
    'Yesterday: export. Today: import.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:386',
    'app/test/notebook_transfer_test.dart',
    'A note with no title.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:516',
    'app/test/notebook_transfer_test.dart',
    'What I wrote.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:530',
    'app/test/notebook_transfer_test.dart',
    'Something new.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:603',
    'app/test/notebook_transfer_test.dart',
    'What I wrote.',
  ),
  CorpusBody(
    'app/test/notebook_transfer_test.dart:641',
    'app/test/notebook_transfer_test.dart',
    'What I wrote.',
  ),
  CorpusBody(
    'app/test/notes_accessibility_test.dart:34',
    'app/test/notes_accessibility_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/notes_flow_test.dart:190',
    'app/test/notes_flow_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/notes_flow_test.dart:215',
    'app/test/notes_flow_test.dart',
    'Nothing here yet.',
  ),
  CorpusBody(
    'app/test/notes_flow_test.dart:250',
    'app/test/notes_flow_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/notes_flow_test.dart:281',
    'app/test/notes_flow_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/notes_flow_test.dart:311',
    'app/test/notes_flow_test.dart',
    'Nothing here yet.',
  ),
  CorpusBody(
    'app/test/notes_flow_test.dart:341',
    'app/test/notes_flow_test.dart',
    'Nothing here yet.',
  ),
  CorpusBody(
    'app/test/notes_flow_test.dart:384',
    'app/test/notes_flow_test.dart',
    'Alpha body.',
  ),
  CorpusBody(
    'app/test/notes_flow_test.dart:390',
    'app/test/notes_flow_test.dart',
    'Zebra body.',
  ),
  CorpusBody(
    'app/test/notes_search_seam_test.dart:76',
    'app/test/notes_search_seam_test.dart',
    'The saddle needs replacing.',
  ),
  CorpusBody(
    'app/test/notes_search_seam_test.dart:86',
    'app/test/notes_search_seam_test.dart',
    'The saddle needs replacing. The chain is worn out.',
  ),
  CorpusBody(
    'app/test/notes_search_test.dart:231',
    'app/test/notes_search_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/notes_search_test.dart:255',
    'app/test/notes_search_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/notes_search_test.dart:293',
    'app/test/notes_search_test.dart',
    'The spare key is under the third flowerpot.\n\nThe shed key is in the tin.',
  ),
  CorpusBody(
    'app/test/notes_search_test.dart:320',
    'app/test/notes_search_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/notes_search_test.dart:385',
    'app/test/notes_search_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/notes_search_test.dart:409',
    'app/test/notes_search_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/notes_search_test.dart:442',
    'app/test/notes_search_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/open_note_navigation_test.dart:26',
    'app/test/open_note_navigation_test.dart',
    'The spare key is under the third flowerpot on the left.',
  ),
  CorpusBody(
    'app/test/portable_accessibility_test.dart:49',
    'app/test/portable_accessibility_test.dart',
    'What they wrote.',
  ),
  CorpusBody(
    'app/test/portable_accessibility_test.dart:55',
    'app/test/portable_accessibility_test.dart',
    'Something new.',
  ),
  CorpusBody(
    'app/test/portable_accessibility_test.dart:106',
    'app/test/portable_accessibility_test.dart',
    'What I wrote.',
  ),
  CorpusBody(
    'app/test/portable_accessibility_test.dart:205',
    'app/test/portable_accessibility_test.dart',
    'A note that was not here before.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:117',
    'app/test/portable_screen_test.dart',
    'The 2019 brick is still closed.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:147',
    'app/test/portable_screen_test.dart',
    'What I wrote.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:155',
    'app/test/portable_screen_test.dart',
    'What they wrote.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:161',
    'app/test/portable_screen_test.dart',
    'Something new.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:192',
    'app/test/portable_screen_test.dart',
    'What I wrote.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:200',
    'app/test/portable_screen_test.dart',
    'What they wrote.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:237',
    'app/test/portable_screen_test.dart',
    'What I wrote.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:245',
    'app/test/portable_screen_test.dart',
    'What they wrote.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:251',
    'app/test/portable_screen_test.dart',
    'Something new.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:379',
    'app/test/portable_screen_test.dart',
    'The 2019 brick is still closed.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:386',
    'app/test/portable_screen_test.dart',
    'The 2019 brick is still closed.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:412',
    'app/test/portable_screen_test.dart',
    'The 2019 brick is still closed.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:417',
    'app/test/portable_screen_test.dart',
    'The 2019 brick is still closed.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:453',
    'app/test/portable_screen_test.dart',
    'The 2019 brick is still closed.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:461',
    'app/test/portable_screen_test.dart',
    'The 2019 brick is still closed.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:493',
    'app/test/portable_screen_test.dart',
    'The 2019 brick is still closed.',
  ),
  CorpusBody(
    'app/test/portable_screen_test.dart:497',
    'app/test/portable_screen_test.dart',
    'The 2019 brick is still closed.',
  ),
  CorpusBody(
    'app/test/settings_screen_test.dart:63',
    'app/test/settings_screen_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/write_refresh_test.dart:78',
    'app/test/write_refresh_test.dart',
    'The spare key is under the third flowerpot.',
  ),
  CorpusBody(
    'app/test/write_refresh_test.dart:199',
    'app/test/write_refresh_test.dart',
    'Brought back from a file.',
  ),
  CorpusBody(
    'packages/synapse_core/test/notebook_export_test.dart:28',
    'packages/synapse_core/test/notebook_export_test.dart',
    '# Tasting notes\n\nThe 2019 brick is still closed.\n',
  ),
  CorpusBody(
    'packages/synapse_core/test/notebook_export_test.dart:40',
    'packages/synapse_core/test/notebook_export_test.dart',
    'No title.\n',
  ),
  CorpusBody(
    'packages/synapse_core/test/notebook_export_test.dart:280',
    'packages/synapse_core/test/notebook_export_test.dart',
    '',
  ),
  CorpusBody(
    'packages/synapse_core/test/notebook_import_test.dart:62',
    'packages/synapse_core/test/notebook_import_test.dart',
    'B',
  ),
  CorpusBody(
    'packages/synapse_core/test/notebook_import_test.dart:76',
    'packages/synapse_core/test/notebook_import_test.dart',
    'The imported text.',
  ),
  CorpusBody(
    'packages/synapse_core/test/notebook_import_test.dart:77',
    'packages/synapse_core/test/notebook_import_test.dart',
    'The text already here.',
  ),
  CorpusBody(
    'packages/synapse_core/test/notebook_import_test.dart:136',
    'packages/synapse_core/test/notebook_import_test.dart',
    'incoming',
  ),
  CorpusBody(
    'packages/synapse_core/test/notebook_import_test.dart:136',
    'packages/synapse_core/test/notebook_import_test.dart',
    'new',
  ),
  CorpusBody(
    'packages/synapse_core/test/notebook_import_test.dart:137',
    'packages/synapse_core/test/notebook_import_test.dart',
    'local',
  ),
  CorpusBody(
    'packages/synapse_core/test/notebook_import_test.dart:149',
    'packages/synapse_core/test/notebook_import_test.dart',
    'incoming',
  ),
  CorpusBody(
    'packages/synapse_core/test/notebook_import_test.dart:149',
    'packages/synapse_core/test/notebook_import_test.dart',
    'incoming two',
  ),
  CorpusBody(
    'packages/synapse_core/test/notebook_import_test.dart:150',
    'packages/synapse_core/test/notebook_import_test.dart',
    'local',
  ),
  CorpusBody(
    'packages/synapse_core/test/notebook_import_test.dart:150',
    'packages/synapse_core/test/notebook_import_test.dart',
    'local two',
  ),
  CorpusBody(
    'packages/synapse_core/test/notebook_import_test.dart:227',
    'packages/synapse_core/test/notebook_import_test.dart',
    'Some text.',
  ),
];
