const { createClient } = require('@supabase/supabase-js');
const ws = require('ws');
require('dotenv').config();

const supabaseUrl = process.env.SUPABASE_URL;
const supabaseKey = process.env.SUPABASE_KEY;

if (!supabaseUrl || !supabaseKey) {
  console.error('Error: SUPABASE_URL and SUPABASE_KEY must be defined in .env file.');
  process.exit(1);
}

// Create the Supabase client and explicitly set the WebSocket transport for Node.js < 22
const supabase = createClient(supabaseUrl, supabaseKey, {
  auth: {
    persistSession: false // Recommended for backend/server execution
  },
  realtime: {
    transport: ws
  }
});

module.exports = supabase;