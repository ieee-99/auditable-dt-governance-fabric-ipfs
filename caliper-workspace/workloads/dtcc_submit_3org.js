'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class DtccSubmit3Org extends WorkloadModuleBase {
  async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
    await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);
    this.txIndex = 0;
    this.contractId = this.roundArguments.contractId || 'dtcc';
    this.twinId = this.roundArguments.twinId || 'TWIN_A';
    this.ruleId = this.roundArguments.ruleId || 'RULE_TEMP_HIGH';
    this.action = this.roundArguments.action || 'REDUCE_SPEED';
    this.priority = this.roundArguments.priority || 'HIGH';
  }

  _pickInvoker() {
    const idx = this.workerIndex % 3;
    if (idx === 0) return 'org1admin';
    if (idx === 1) return 'org2admin';
    return 'org3admin';
  }

  async submitTransaction() {
    this.txIndex++;
    const id = `DT_${Date.now()}_${this.workerIndex}_${this.txIndex}`;
    const data = `temp=${80 + (this.txIndex % 20)};pressure=${(10 + (this.txIndex % 5)) / 10}`;
    const cid = `bafy_caliper_${this.workerIndex}_${this.txIndex}`;

    const request = {
      contractId: this.contractId,
      contractFunction: 'SubmitDecision',
      invokerIdentity: this._pickInvoker(),
      contractArguments: [id, this.twinId, this.ruleId, this.action, this.priority, data, cid],
      readOnly: false
    };

    return this.sutAdapter.sendRequests(request);
  }
}

function createWorkloadModule() {
  return new DtccSubmit3Org();
}

module.exports.createWorkloadModule = createWorkloadModule;
