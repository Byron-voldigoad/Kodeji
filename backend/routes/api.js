const express = require('express');
const router = express.Router();

const { getDailyConcept, triggerCronGeneration } = require('../controllers/conceptController');
const { generateQuiz } = require('../controllers/quizController');
const { handleChat } = require('../controllers/chatController');
const { saveUserConfig, triggerTestNotification } = require('../controllers/userController');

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

// Client log reporting endpoint for debugging release builds
router.post('/log', (req, res) => {
  console.log(`[CLIENT-SIDE LOG] [${new Date().toISOString()}]:`, req.body);
  res.sendStatus(200);
});

module.exports = router;