import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import cron from 'node-cron';
import { VaultMonitor } from './services/VaultMonitor';
import { VaultRebalancer } from './services/VaultRebalancer';
import { apiRoutes } from './routes/api';

dotenv.config();

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(express.json());

// Routes
app.use('/api', apiRoutes);

// Health check
app.get('/health', (req, res) => {
  res.json({ status: 'healthy', timestamp: new Date().toISOString() });
});

// Initialize services
const vaultMonitor = new VaultMonitor();
const vaultRebalancer = new VaultRebalancer();

// Start monitoring and rebalancing
vaultMonitor.start();
vaultRebalancer.start();

// Schedule rebalancing every 5 minutes
cron.schedule('*/5 * * * *', async () => {
  try {
    console.log('Running scheduled rebalancing check...');
    await vaultRebalancer.checkAndRebalance();
  } catch (error) {
    console.error('Error in scheduled rebalancing:', error);
  }
});

app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});
