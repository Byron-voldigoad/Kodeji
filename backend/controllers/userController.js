const supabase = require('../config/supabase');
const { testBroadcastToAll } = require('../services/notificationService'); // <-- ADD IMPORT


/**
 * Registers or updates a user configuration in Supabase based on their FCM token
 */
async function saveUserConfig(req, res) {
  const { fcm_token, framework_active, language } = req.body;

  if (!fcm_token) {
    return res.status(400).json({ error: 'FCM Token is required' });
  }

  try {
    const { data, error } = await supabase
      .from('user_config')
      .upsert({
        fcm_token: fcm_token,
        framework_active: framework_active || 'flutter',
        language: language || 'fr'
      })
      .select()
      .single();

    if (error) throw error;

    return res.status(200).json({ success: true, config: data });
  } catch (error) {
    console.error('Database write error in user configuration controller:', error);
    return res.status(500).json({ error: 'Failed to synchronize user configuration' });
  }
}

async function saveQuizScore(req, res) {
  const { fcm_token, framework, topic, score, total } = req.body;
  if (!fcm_token || !framework || !topic || !Number.isInteger(score) || !Number.isInteger(total)) {
    return res.status(400).json({ error: 'fcm_token, framework, topic, score, and total are required' });
  }
  if (score < 0 || total < 1 || score > total) {
    return res.status(400).json({ error: 'Invalid quiz score' });
  }

  try {
    const { data, error } = await supabase
      .from('quiz_scores')
      .insert([{ fcm_token, framework: framework.toLowerCase(), topic, score, total }])
      .select()
      .single();
    if (error) throw error;
    return res.status(201).json({ success: true, score: data });
  } catch (error) {
    console.error('Quiz score write error:', error);
    return res.status(500).json({ error: 'Failed to save quiz score' });
  }
}

async function getUserProgression(req, res) {
  const { fcm_token, framework } = req.body;
  if (!fcm_token || !framework) {
    return res.status(400).json({ error: 'fcm_token and framework are required' });
  }

  try {
    const normalizedFramework = framework.toLowerCase();
    const { data: repetitions, error: repetitionsError } = await supabase
      .from('spaced_repetition')
      .select('concept_id, interval_days, next_review')
      .eq('fcm_token', fcm_token);
    if (repetitionsError) throw repetitionsError;

    const conceptIds = (repetitions || []).map((item) => item.concept_id);
    let concepts = [];
    if (conceptIds.length) {
      const { data, error } = await supabase.from('concepts').select('id, title').in('id', conceptIds).eq('framework', normalizedFramework);
      if (error) throw error;
      const names = new Map((data || []).map((concept) => [concept.id, concept.title]));
      concepts = repetitions.filter((item) => names.has(item.concept_id)).map((item) => ({ ...item, id: item.concept_id, title: names.get(item.concept_id) })).sort((a, b) => new Date(a.next_review) - new Date(b.next_review));
    }

    const { data: scores, error: scoresError } = await supabase.from('quiz_scores').select('topic, score, total, created_at').eq('fcm_token', fcm_token).eq('framework', normalizedFramework).order('created_at', { ascending: false });
    if (scoresError) throw scoresError;
    const { data: milestones, error: milestonesError } = await supabase.from('mastery_events').select('concept_id, mastered_at').eq('fcm_token', fcm_token).order('mastered_at', { ascending: true });
    if (milestonesError) throw milestonesError;

    const activeConceptIds = new Set(concepts.map((item) => item.id));
    let count = 0;
    const masteryTimeline = (milestones || [])
      .filter((event) => activeConceptIds.has(event.concept_id))
      .map((event) => ({ date: event.mastered_at, count: ++count }));
    const mastered = concepts.filter((item) => item.interval_days > 7).length;
    return res.status(200).json({ stats: { total_concepts: concepts.length, mastered, learning: concepts.length - mastered }, concepts, quiz_history: scores || [], mastery_timeline: masteryTimeline });
  } catch (error) {
    console.error('Progression read error:', error);
    return res.status(500).json({ error: 'Failed to load progression' });
  }
}

module.exports = {
  saveUserConfig
};

// Direct trigger for testing purposes
async function triggerTestNotification(req, res) {
  const clientSecret = req.headers['x-cron-secret'];
  const serverSecret = process.env.CRON_SECRET;

  if (!serverSecret || clientSecret !== serverSecret) {
    return res.status(401).json({ error: 'Unauthorized' });
  }

  try {
    const result = await testBroadcastToAll(
      '🔔 Test de Notification KODEJI',
      'Félicitations ! La connexion avec votre Redmi 10 fonctionne correctement.'
    );
    return res.status(200).json(result);
  } catch (error) {
    return res.status(500).json({ error: error.message });
  }
}

// Export the new method
module.exports = {
  saveUserConfig,
  saveQuizScore,
  getUserProgression,
  triggerTestNotification // <-- ADD THIS
};
