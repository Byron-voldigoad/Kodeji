const express = require('express');
const router = express.Router();

const { getDailyConcept, triggerCronGeneration } = require('../controllers/conceptController');
const { generateQuiz } = require('../controllers/quizController');
const { handleChat } = require('../controllers/chatController');
const { saveUserConfig } = require('../controllers/userController'); // <-- NOUVEAU

// Route configurations
router.post('/concept', getDailyConcept);
router.post('/quiz', generateQuiz);
router.post('/chat', handleChat);

// Secure Cron Trigger endpoint
router.post('/cron/generate', triggerCronGeneration);

// User configuration endpoint
router.post('/user/config', saveUserConfig); // <-- NOUVEAU
const { saveUserConfig, triggerTestNotification } = require('../controllers/userController'); // <-- MODIFIED

// Add this route under your other configurations
router.post('/user/test-push', triggerTestNotification);

module.exports = router;