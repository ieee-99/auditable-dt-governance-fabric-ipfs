'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class AppFloodDecisionDuplicate extends WorkloadModuleBase {
  constructor() {
    super();
    this.txIndex = 0;
  }

  async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
    await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);
    this.workerIndex = workerIndex;
    this.contractId = roundArguments.contractId || 'decision';
    this.contractFunction = roundArguments.contractFunction || 'SubmitDecision';
    this.dtId = roundArguments.dtId || 'DT_MALICIOUS_DUPLICATE';
    this.fixedDecisionId = roundArguments.fixedDecisionId || `DT_APPF_DUPLICATE_FIXED_${Date.now()}`;
  }

  async submitTransaction() {
    const ts = Date.now();
    const context = {
      worker: this.workerIndex,
      txIndex: this.txIndex++,
      ts,
      attackType: 'application_layer_decision_flooding',
      mode: 'duplicate',
      source: this.dtId
    };

    return this.sutAdapter.sendRequests({
      contractId: this.contractId,
      contractFunction: this.contractFunction,
      invokerIdentity: 'AdminOrg1A',
      contractArguments: [
        this.fixedDecisionId,
        this.dtId,
        'rule_app_flood_duplicate',
        'APP_FLOOD_DUPLICATE_ACTION',
        'MEDIUM',
        JSON.stringify(context),
        'QmAppFloodDuplicate'
      ],
      timeout: 30
    });
  }
}

module.exports.createWorkloadModule = () => new AppFloodDecisionDuplicate();
