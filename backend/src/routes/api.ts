import { Router } from 'express';
import { VaultMonitor } from '../services/VaultMonitor';

const router = Router();
const vaultMonitor = new VaultMonitor();

// Get vault metrics
router.get('/metrics', async (req, res) => {
  try {
    const metrics = await vaultMonitor.getVaultMetrics();
    res.json(metrics);
  } catch (error) {
    res.status(500).json({ error: 'Failed to get vault metrics' });
  }
});

// Get vault health
router.get('/health', async (req, res) => {
  try {
    const metrics = await vaultMonitor.getVaultMetrics();
    res.json({
      status: 'healthy',
      totalAssets: metrics.totalAssets.toString(),
      totalSupply: metrics.totalSupply.toString(),
      exchangeRate: metrics.exchangeRate.toString(),
      apy: metrics.apy
    });
  } catch (error) {
    res.status(500).json({ error: 'Vault health check failed' });
  }
});

export { router as apiRoutes };
