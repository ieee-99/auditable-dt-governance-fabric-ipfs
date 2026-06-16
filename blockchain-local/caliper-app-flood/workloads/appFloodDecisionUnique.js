'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class AppFloodDecisionUnique extends WorkloadModuleBase {
  constructor() {
    super();
    this.txIndex = 0;
  }

  async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
    await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);
    this.workerIndex = workerIndex;
    this.contractId = roundArguments.contractId || 'decision';
    this.contractFunction = roundArguments.contractFunction || 'SubmitDecision';
    this.assetPrefix = roundArguments.assetPrefix || 'DT_APPF_UNIQUE';
    this.dtId = roundArguments.dtId || 'DT_MALICIOUS_UNIQUE';
  }

  async submitTransaction() {
    const ts = Date.now();
    const id = `${this.assetPrefix}_w${this.workerIndex}_${ts}_${this.txIndex++}`;
    const context = {
      worker: this.workerIndex,
      ts,
      attackType: 'application_layer_decision_flooding',
      mode: 'unique',
      source: this.dtId
    };

    return this.sutAdapter.sendRequests({
      contractId: this.contractId,
      contractFunction: this.contractFunction,
      invokerIdentity: 'AdminOrg1A',
      contractArguments: [
        id,
        this.dtId,
        'rule_app_flood_unique',
        'APP_FLOOD_ACTION',
        'MEDIUM',
        JSON.stringify(context),
        'QmAppFloodUnique'
      ],
      timeout: 30
    });
  }
}

module.exports.createWorkloadModule = () => new AppFloodDecisionUnique();
