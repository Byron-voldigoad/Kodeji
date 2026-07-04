const express = require('express');
const router = express.Router();

const { getDailyConcept, triggerCronGeneration } = require('../controllers/conceptController');
const { generateQuiz } = require('../controllers/quizController');
const { handleChat } = require('../controllers/chatController');

// Route configurations
router.post('/concept', getDailyConcept);
router.post('/quiz', generateQuiz);
router.post('/chat', handleChat);

// Secure Cron Trigger endpoint
router.post('/cron/generate', triggerCronGeneration);

module.exports = router;