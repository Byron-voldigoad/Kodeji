const { generateJSON } = require('../services/groqService');

async function generateQuiz(req, res) {
  const { framework, topic, language } = req.body;

  if (!framework || !topic || !language) {
    return res.status(400).json({ error: 'Framework, topic, and language are required' });
  }

  try {
    const systemPrompt = `You are a professional interviewer testing technical concepts.
You must return a JSON object containing exactly 5 Multiple Choice Questions (QCM).
Output MUST follow this exact JSON structure:
{
  "questions": [
    {
      "question": "The question text",
      "options": ["Option A", "Option B", "Option C", "Option D"],
      "correct_answer_index": 0, // 0-based index of correct option
      "explanation": "Detailed explanation of why this answer is correct and others are not"
    }
  ]
}`;

    const userPrompt = `Generate a 5-question multiple-choice quiz about "${topic}" in "${framework}".
Language: "${language}".
The difficulty should be interview-level. Ensure the questions test core mechanics and not just trivia.`;

    const quizData = await generateJSON(systemPrompt, userPrompt);
    return res.status(200).json(quizData);
  } catch (error) {
    console.error('Quiz generation controller error:', error);
    return res.status(500).json({ error: 'Failed to generate quiz' });
  }
}

module.exports = {
  generateQuiz
};