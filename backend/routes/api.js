const express = require('express');
const router = express.Router();

const { getDailyConcept, triggerCronGeneration } = require('../controllers/conceptController');
const { generateQuiz } = require('../controllers/quizController');
const { handleChat } = require('../controllers/chatController');
const { saveUserConfig, triggerTestNotification, saveQuizScore, getUserProgression } = require('../controllers/userController');
const { registerReview, getDueConcepts } = require('../controllers/spacedRepetitionController');

// Route configurations
router.post('/concept', getDailyConcept);
router.post('/quiz', generateQuiz);
router.post('/chat', handleChat);

// Secure Cron Trigger endpoint
router.post('/cron/generate', triggerCronGeneration);

// User configuration endpoint
router.post('/user/config', saveUserConfig);

// Direct trigger for testing notifications
router.post('/user/test-push', triggerTestNotification);
router.post('/quiz/score', saveQuizScore);
router.post('/user/progression', getUserProgression);

// Spaced Repetition endpoints
router.post('/spaced-repetition/review', registerReview);
router.post('/spaced-repetition/due', getDueConcepts);

// Client log reporting endpoint for debugging release builds
router.post('/log', (req, res) => {
  console.log(`[CLIENT-SIDE LOG] [${new Date().toISOString()}]:`, req.body);
  res.sendStatus(200);
});

module.exports = router;
