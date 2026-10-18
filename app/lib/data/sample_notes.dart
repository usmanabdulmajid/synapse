library;

class SampleNote {
  const SampleNote({
    required this.id,
    required this.title,
    required this.body,
    required this.daysAgo,
    this.paper,
  });

  final String id;

  final String title;

  final String body;

  final int daysAgo;

  final String? paper;
}

const List<SampleNote> sampleNotes = [
  SampleNote(
    id: 'demo-coffee',
    title: 'Coffee at home',
    daysAgo: 2,
    paper: 'peach',
    body:
        'Espresso tastes sour when the water is too cold and bitter when it is '
        'too hot.\n\n'
        'I settled on 93 degrees for the dark roast and 95 for the light one. '
        'The grinder setting matters more than the temperature, though — two '
        'clicks finer fixed the sourness that the temperature never did.',
  ),
  SampleNote(
    id: 'demo-tea',
    title: 'Tea temperatures',
    daysAgo: 9,
    paper: 'sage',
    body:
        'Green tea is best at about 80 degrees. Boiling water on a green tea '
        'makes it bitter and grassy.\n\n'
        'Black tea wants the water right off the boil, around 95 to 100. Oolong '
        'sits in between at roughly 85.',
  ),
  SampleNote(
    id: 'demo-espresso',
    title: 'Espresso dial-in notes',
    daysAgo: 4,
    paper: 'lavender',
    body:
        'Aim for a 1:2 ratio in about 28 seconds. If it runs faster than 25 '
        'seconds the grind is too coarse and the shot will taste thin.\n\n'
        'The scale was worth more than the pressure gauge. Weighing the output '
        'removed all the guesswork.',
  ),
  SampleNote(
    id: 'demo-move-in',
    title: 'Move-in day',
    daysAgo: 40,
    body:
        'Front door code is 4417. The spare key is under the third flowerpot on '
        'the left, behind the lavender.\n\n'
        'The water shut-off valve is in the cupboard under the kitchen sink, '
        'behind the cleaning bottles. The fuse box is in the hallway, and the '
        'label for the kitchen circuit is the one that has fallen off.',
  ),
  SampleNote(
    id: 'demo-bike',
    title: 'Bike maintenance',
    daysAgo: 16,
    paper: 'pink',
    body:
        'Replace the chain at around two thousand kilometres, or sooner if a '
        'ruler shows more than half a percent of stretch.\n\n'
        'The rear brake pads wear roughly twice as fast as the front. Check '
        'them every couple of months rather than waiting for the noise.\n\n'
        'Tyre pressure: 65 psi on the road tyres, 30 on the gravel ones. The '
        'gravel tyres lose about 5 psi a week, so they need checking before '
        'every ride rather than every month.',
  ),
  SampleNote(
    id: 'demo-standup',
    title: 'Standup notes',
    daysAgo: 1,
    paper: 'yellow',
    body:
        'Blocked on the staging database — the migration has not run yet, so '
        'the integration tests fail locally.\n\n'
        'Pairing with Sam on Thursday to look at the retry logic in the upload '
        'queue.',
  ),
  SampleNote(
    id: 'demo-reading',
    title: 'Reading list',
    daysAgo: 21,
    body:
        'Half-finished: the one about the history of measurement. The chapter '
        'on the metre was better than the chapter on time.\n\n'
        'Want to read: something on how databases handle concurrent writes, '
        'because the retry bug at work keeps coming back to that.',
  ),
];

bool hasSampleNotes(Iterable<String> existingIds) {
  final ids = existingIds.toSet();
  return sampleNotes.any((note) => ids.contains(note.id));
}
