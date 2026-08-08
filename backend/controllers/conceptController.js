const supabase = require('../config/supabase');
const { generateJSON } = require('../services/groqService');
const { broadcastDailyConcept } = require('../services/notificationService');

const FRAMEWORKS = ['flutter', 'angular'];
const LANGUAGES = ['fr', 'en'];

const SYSTEM_PROMPT = `You are an expert mobile and frontend developer educator.
You must return only a JSON object containing a learning concept for developers.
Output MUST follow this exact JSON structure:
{
  "title": "Title of the concept",
  "active_recall_question": "A provocative question to ask before showing the explanation (Active Recall)",
  "explanation": "Clear, concise conceptual explanation with markdown formatting",
  "code_example": "A code example demonstrating the usage in production-ready syntax",
  "key_point": "One main takeaway that helps the user retain this knowledge",
  "daily_challenge": "A brief hands-on exercise prompt for the user",
  "daily_challenge_solution": "The correct implementation or solution snippet"
}`;

/**
 * Handles fetching or generating daily concepts on demand
 */
async function getDailyConcept(req, res) {
  const { framework, language, random } = req.body;

  if (!framework || !language) {
    return res.status(400).json({ error: 'Framework and language parameters are required' });
  }

  try {
    const today = new Date().toISOString().split('T')[0];

    if (random !== true) {
      const { data: cachedRows, error: fetchError } = await supabase
        .from('concepts')
        .select('*')
        .eq('framework', framework.toLowerCase())
        .eq('language', language.toLowerCase())
        .eq('date', today)
        .order('date', { ascending: false })
        .limit(1);

      if (fetchError) throw fetchError;

      const cachedConcept = cachedRows?.[0] ?? null;

      if (cachedConcept) {
        return res.status(200).json({ ...cachedConcept, cached: true });
      }
    }

    const userPrompt = `Generate an advanced and highly technical daily learning concept about the framework: "${framework}".
The output must be in the following language: "${language}".
Choose a random, highly specific topic (e.g., Change Detection, Dependency Injection, State management, Widget lifecycle, rendering, architecture, etc.).
Make sure the explanations are accessible to junior-to-mid level developers but still technical and accurate.`;

    const generatedContent = await generateJSON(SYSTEM_PROMPT, userPrompt);

    const { data: insertedRows, error: insertError } = await supabase
      .from('concepts')
      .insert([
        {
          framework: framework.toLowerCase(),
          language: language.toLowerCase(),
          title: generatedContent.title,
          content: generatedContent,
          date: random ? null : today
        }
      ])
      .select();

    if (insertError) {
      // If a concurrent request already inserted today's concept (race condition),
      // gracefully fall back to fetching whichever row is available
      const { data: fallbackRows } = await supabase
        .from('concepts')
        .select('*')
        .eq('framework', framework.toLowerCase())
        .eq('language', language.toLowerCase())
        .eq('date', today)
        .limit(1);

      if (fallbackRows?.[0]) {
        return res.status(200).json({ ...fallbackRows[0], cached: true });
      }
      throw insertError;
    }

    return res.status(200).json({ ...insertedRows[0], cached: false });
  } catch (error) {
    console.error('Concept generation controller error:', error);
    return res.status(500).json({ error: 'Failed to process daily concept request' });
  }
}

/**
 * Secure Endpoint designed for external Cron Triggers
 * Generates and caches concepts for all frameworks and languages for the day
 */
async function triggerCronGeneration(req, res) {
  // Authorization verification using custom header
  const clientSecret = req.headers['x-cron-secret'];
  const serverSecret = process.env.CRON_SECRET;

  if (!serverSecret || clientSecret !== serverSecret) {
    return res.status(401).json({ error: 'Unauthorized. Invalid or missing secret token.' });
  }

  const today = new Date().toISOString().split('T')[0];
  const executionResults = [];

  try {
    for (const framework of FRAMEWORKS) {
      for (const language of LANGUAGES) {
        // Double check cache to avoid double-charging API credits
        const { data: existingConcept, error: fetchError } = await supabase
          .from('concepts')
          .select('id')
          .eq('framework', framework)
          .eq('language', language)
          .eq('date', today)
          .maybeSingle();

        if (fetchError) {
          executionResults.push({ framework, language, status: 'failed', error: fetchError.message });
          continue;
        }

        if (existingConcept) {
          executionResults.push({ framework, language, status: 'skipped_already_cached' });
          continue;
        }

        // Generate via Groq
        const userPrompt = `Generate an advanced and highly technical daily learning concept about the framework: "${framework}".
The output must be in the following language: "${language}".
Choose a random, highly specific topic (e.g., Change Detection, Dependency Injection, State management, Widget lifecycle, rendering, architecture, etc.).`;

        const generatedContent = await generateJSON(SYSTEM_PROMPT, userPrompt);

        // Store inside Database
        const { error: insertError } = await supabase
          .from('concepts')
          .insert([
            {
              framework: framework,
              language: language,
              title: generatedContent.title,
              content: generatedContent,
              date: today
            }
          ]);

        if (insertError) {
          executionResults.push({ framework, language, status: 'insert_failed', error: insertError.message });
        } else {
          executionResults.push({ framework, language, status: 'successfully_generated_and_cached', title: generatedContent.title });
          
          // Trigger the FCM notification dispatch
          const teaser = language === 'fr' 
            ? 'Découvrez votre concept de développement du jour !' 
            : 'Check out your development concept of the day!';
            
          await broadcastDailyConcept(framework, language, generatedContent.title, teaser);
        }
      }
    }

    return res.status(200).json({
      status: 'completed',
      date: today,
      results: executionResults
    });
  } catch (error) {
    console.error('Cron controller execution crash:', error);
    return res.status(500).json({ error: 'Internal system error during cron execution' });
  }
}

module.exports = {
  getDailyConcept,
  triggerCronGeneration
};