const admin = require('../config/firebase');
const supabase = require('../config/supabase');

/**
 * Broadcasts a push notification to all users matching a specific framework and language
 * @param {string} framework 
 * @param {string} language 
 * @param {string} title 
 * @param {string} teaser 
 */
async function broadcastDailyConcept(framework, language, title, teaser) {
  try {
    // 1. Fetch FCM tokens from Supabase user_config table
    const { data: users, error } = await supabase
      .from('user_config')
      .select('fcm_token')
      .eq('framework_active', framework.toLowerCase())
      .eq('language', language.toLowerCase());

    if (error) {
      console.error('Error fetching FCM tokens from Supabase:', error);
      return;
    }

    if (!users || users.length === 0) {
      console.log(`No active users registered for [${framework}] in [${language}].`);
      return;
    }

    // Extract valid, non-null tokens
    const tokens = users.map(user => user.fcm_token).filter(token => token);
    if (tokens.length === 0) return;

    // 2. Build the multicast payload structure
    const payload = {
      notification: {
        title: title,
        body: teaser,
      },
      data: {
        framework: framework,
        language: language,
        click_action: 'FLUTTER_NOTIFICATION_CLICK', // Required for Android background click
        type: 'daily_concept'
      },
      tokens: tokens
    };

    // 3. Send via Firebase Admin multicast API
    const response = await admin.messaging().sendEachForMulticast(payload);
    console.log(`Successfully broadcasted concept to ${response.successCount} devices (${response.failureCount} failed).`);
  } catch (error) {
    console.error('FCM Multicast broadcast failed:', error);
  }
}

module.exports = {
  broadcastDailyConcept
};

// Add this helper to send a test push to absolutely every registered token
async function testBroadcastToAll(title, body) {
  try {
    const { data: users, error } = await supabase
      .from('user_config')
      .select('fcm_token');

    if (error) throw error;

    if (!users || users.length === 0) {
      console.log('FCM Test: No registered users found in user_config table.');
      return { success: false, reason: 'No registered tokens in database' };
    }

    const tokens = users.map(user => user.fcm_token).filter(token => token);
    if (tokens.length === 0) {
      return { success: false, reason: 'Tokens list is empty' };
    }

    const payload = {
      notification: {
        title: title,
        body: body,
      },
      data: {
        type: 'test_notification'
      },
      tokens: tokens
    };

    const response = await admin.messaging().sendEachForMulticast(payload);
    console.log(`FCM Test: Sent to ${response.successCount} devices.`);
    return { success: true, count: response.successCount };
  } catch (error) {
    console.error('FCM Test: Direct multicast failed:', error);
    throw error;
  }
}

// Export the new function alongside the existing one
module.exports = {
  broadcastDailyConcept,
  testBroadcastToAll // <-- ADD THIS
};