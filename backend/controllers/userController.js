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
  triggerTestNotification // <-- ADD THIS
};