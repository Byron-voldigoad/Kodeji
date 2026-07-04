const Groq = require('groq-sdk');
require('dotenv').config();

const groq = new Groq({ apiKey: process.env.GROQ_API_KEY });
const modelName = process.env.GROQ_MODEL || 'llama-3.3-70b-versatile';

/**
 * Sends a structured prompt to Groq API and expects a JSON response
 * @param {string} systemPrompt 
 * @param {string} userPrompt 
 * @returns {Promise<object>} Parsed JSON content
 */
async function generateJSON(systemPrompt, userPrompt) {
  try {
    const chatCompletion = await groq.chat.completions.create({
      messages: [
        { role: 'system', content: systemPrompt },
        { role: 'user', content: userPrompt }
      ],
      model: modelName,
      response_format: { type: 'json_object' }
    });

    const rawContent = chatCompletion.choices[0].message.content;
    return JSON.parse(rawContent);
  } catch (error) {
    console.error('Error calling Groq API for JSON generation:', error);
    throw error;
  }
}

/**
 * Standard conversational chat with history
 * @param {Array} messages 
 * @returns {Promise<string>}
 */
async function generateChatResponse(messages) {
  try {
    const chatCompletion = await groq.chat.completions.create({
      messages: messages,
      model: modelName
    });
    return chatCompletion.choices[0].message.content;
  } catch (error) {
    console.error('Error calling Groq API for Chat:', error);
    throw error;
  }
}

module.exports = {
  generateJSON,
  generateChatResponse
};