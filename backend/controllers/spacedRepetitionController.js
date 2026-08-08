const supabase = require('../config/supabase');

/**
 * Calculates the next review date and interval based on user rating (Anki SM-2 Algorithm)
 */
async function registerReview(req, res) {
  const { fcm_token, concept_id, rating } = req.body; 
  // rating values: 1 = Again (À revoir), 2 = Hard (Difficile), 3 = Good (Correct), 4 = Easy (Facile)

  if (!fcm_token || !concept_id || !rating) {
    return res.status(400).json({ error: 'fcm_token, concept_id, and rating are required' });
  }

  try {
    // 1. Fetch current spaced repetition entry if exists
    const { data: current, error: fetchError } = await supabase
      .from('spaced_repetition')
      .select('*')
      .eq('concept_id', concept_id)
      .eq('fcm_token', fcm_token)
      .maybeSingle();

    if (fetchError) throw fetchError;

    // Default starting values for SM-2 Algorithm
    let easeFactor = 2.5;
    let intervalDays = 1;

    if (current) {
      easeFactor = current.ease_factor || 2.5;
      intervalDays = current.interval_days || 1;
    }

    // 2. SM-2 / Anki Algorithm Calculations
    if (rating === 1) { // Again (À revoir)
      intervalDays = 1;
      easeFactor = Math.max(1.3, easeFactor - 0.2);
    } else if (rating === 2) { // Hard (Difficile)
      intervalDays = Math.max(1, Math.round(intervalDays * 1.2));
      easeFactor = Math.max(1.3, easeFactor - 0.15);
    } else if (rating === 3) { // Good (Correct)
      intervalDays = Math.round(intervalDays * easeFactor);
      // Ease factor remains unchanged
    } else if (rating === 4) { // Easy (Facile)
      intervalDays = Math.round(intervalDays * easeFactor * 1.3);
      easeFactor = Math.min(5.0, easeFactor + 0.15);
    }

    // Calculate dates
    const now = new Date();
    const nextReview = new Date(now.getTime() + intervalDays * 24 * 60 * 60 * 1000);

    // 3. Upsert newly calculated values to Supabase
    const { data: updatedRecord, error: upsertError } = await supabase
      .from('spaced_repetition')
      .upsert({
        concept_id: concept_id,
        fcm_token: fcm_token,
        last_seen: now.toISOString(),
        next_review: nextReview.toISOString(),
        interval_days: intervalDays,
        ease_factor: easeFactor
      })
      .select()
      .single();

    if (upsertError) throw upsertError;

    const wasMastered = (current?.interval_days || 0) > 7;
    if (intervalDays > 7 && !wasMastered) {
      const { error: milestoneError } = await supabase
        .from('mastery_events')
        .upsert([{ fcm_token, concept_id, mastered_at: now.toISOString() }], { onConflict: 'fcm_token,concept_id', ignoreDuplicates: true });
      if (milestoneError) throw milestoneError;
    }

    return res.status(200).json({ success: true, state: updatedRecord });
  } catch (error) {
    console.error('Error in spaced repetition controller:', error);
    return res.status(500).json({ error: error.message });
  }
}

/**
 * Retrieves all concepts associated with active user that are due for review today
 */
async function getDueConcepts(req, res) {
  const { fcm_token, framework } = req.body;

  if (!fcm_token || !framework) {
    return res.status(400).json({ error: 'fcm_token and framework are required' });
  }

  try {
    const now = new Date().toISOString();

    // 1. Fetch due keys from spaced_repetition table
    const { data: dueRecords, error: fetchError } = await supabase
      .from('spaced_repetition')
      .select('concept_id')
      .eq('fcm_token', fcm_token)
      .lte('next_review', now);

    if (fetchError) throw fetchError;

    if (!dueRecords || dueRecords.length === 0) {
      return res.status(200).json([]);
    }

    const conceptIds = dueRecords.map(record => record.concept_id);

    // 2. Fetch corresponding full concepts in active framework
    const { data: concepts, error: conceptsError } = await supabase
      .from('concepts')
      .select('*')
      .in('id', conceptIds)
      .eq('framework', framework.toLowerCase());

    if (conceptsError) throw conceptsError;

    return res.status(200).json(concepts);
  } catch (error) {
    console.error('Error fetching due concepts:', error);
    return res.status(500).json({ error: error.message });
  }
}

module.exports = {
  registerReview,
  getDueConcepts
};
