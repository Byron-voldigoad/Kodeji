const { generateChatResponse } = require('../services/groqService');

async function handleChat(req, res) {
  const { messages, mode, contextFramework, language } = req.body;

  if (!messages || !Array.isArray(messages)) {
    return res.status(400).json({ error: 'Messages list must be a valid array' });
  }

  try {
    const systemInstructions = {
      role: 'system',
      content: mode === 'feynman' 
        ? `You are an encouraging, critical mentor using the Feynman Technique. 
           The active context is the framework: "${contextFramework || 'Flutter'}". 
           Language: "${language || 'fr'}".
           The user will attempt to explain a programming concept in simple terms.
           Analyze their explanation:
           1. Validate the parts they understood.
           2. Gently highlight parts that are missing, imprecise, or incorrect.
           3. Provide a clear, simple analogy or real-world concept to fix their gaps.
           4. Keep it friendly and concise.`
        : `You are an expert Q&A bot specialized in modern application development.
           The active framework context is: "${contextFramework || 'General dev'}".
           Respond clearly, using Markdown code blocks when sharing scripts or implementation code.
           Language: "${language || 'fr'}".
           Keep your answers concise and accurate for developer training.`
    };

    // Inject system instructions at the top of the message list
    const GroqPayload = [systemInstructions, ...messages];
    const reply = await generateChatResponse(GroqPayload);

    return res.status(200).json({ response: reply });
  } catch (error) {
    console.error('Chat controller error:', error);
    return res.status(500).json({ error: 'An error occurred while communicating with the AI assistant' });
  }
}

module.exports = {
  handleChat
};