package main

import (
	"encoding/json"
	"fmt"
	"strings"
	"time"

	"github.com/hyperledger/fabric-contract-api-go/contractapi"
)

type SmartContract struct {
	contractapi.Contract
}

type Decision struct {
	ID          string `json:"id"`
	TwinID      string `json:"twin_id"`
	RuleID      string `json:"rule_id"`
	Action      string `json:"action"`
	Priority    string `json:"priority"`
	Data        string `json:"data"`
	IPFSCID     string `json:"ipfs_cid"`
	Status      string `json:"status"`
	SubmittedAt string `json:"submitted_at"`
	TxID        string `json:"tx_id"`
}

func txTimeRFC3339Nano(ctx contractapi.TransactionContextInterface) (string, error) {
	ts, err := ctx.GetStub().GetTxTimestamp()
	if err != nil {
		return "", err
	}
	t := time.Unix(ts.Seconds, int64(ts.Nanos)).UTC()
	return t.Format(time.RFC3339Nano), nil
}

func (s *SmartContract) SubmitDecision(
	ctx contractapi.TransactionContextInterface,
	id string,
	twinID string,
	ruleID string,
	action string,
	priority string,
	data string,
	ipfsCID string,
) error {
	existing, err := ctx.GetStub().GetState(id)
	if err != nil {
		return err
	}
	if existing != nil {
		return fmt.Errorf("decision %s already exists", id)
	}

	submittedAt, err := txTimeRFC3339Nano(ctx)
	if err != nil {
		return err
	}

	decision := Decision{
		ID:          id,
		TwinID:      twinID,
		RuleID:      ruleID,
		Action:      action,
		Priority:    priority,
		Data:        data,
		IPFSCID:     ipfsCID,
		Status:      "submitted",
		SubmittedAt: submittedAt,
		TxID:        ctx.GetStub().GetTxID(),
	}

	b, err := json.Marshal(decision)
	if err != nil {
		return err
	}

	return ctx.GetStub().PutState(id, b)
}

func (s *SmartContract) QueryDecision(ctx contractapi.TransactionContextInterface, id string) (*Decision, error) {
	b, err := ctx.GetStub().GetState(id)
	if err != nil {
		return nil, err
	}
	if b == nil {
		return nil, fmt.Errorf("decision %s does not exist", id)
	}

	var d Decision
	if err := json.Unmarshal(b, &d); err != nil {
		return nil, err
	}
	return &d, nil
}

// QueryAllDecisions returns all decisions stored in world state (simple full scan).
func (s *SmartContract) QueryAllDecisions(ctx contractapi.TransactionContextInterface) ([]*Decision, error) {
	iter, err := ctx.GetStub().GetStateByRange("", "")
	if err != nil {
		return nil, err
	}
	defer iter.Close()

	var out []*Decision
	for iter.HasNext() {
		kv, err := iter.Next()
		if err != nil {
			return nil, err
		}

		// Optional: only keep your decision keys
		if !strings.HasPrefix(kv.Key, "DT_") {
			continue
		}

		var d Decision
		if err := json.Unmarshal(kv.Value, &d); err != nil {
			continue
		}
		out = append(out, &d)
	}
	return out, nil
}

// QueryDecisionsByTwin returns all decisions for a given twin_id (simple full scan).
func (s *SmartContract) QueryDecisionsByTwin(ctx contractapi.TransactionContextInterface, twinID string) ([]*Decision, error) {
	iter, err := ctx.GetStub().GetStateByRange("", "")
	if err != nil {
		return nil, err
	}
	defer iter.Close()

	var out []*Decision
	for iter.HasNext() {
		kv, err := iter.Next()
		if err != nil {
			return nil, err
		}

		if !strings.HasPrefix(kv.Key, "DT_") {
			continue
		}

		var d Decision
		if err := json.Unmarshal(kv.Value, &d); err != nil {
			continue
		}

		if d.TwinID == twinID {
			out = append(out, &d)
		}
	}
	return out, nil
}

// QueryDecisionStats returns basic stats for a twin: count + last decision id/time.
func (s *SmartContract) QueryDecisionStats(ctx contractapi.TransactionContextInterface, twinID string) (string, error) {
	decisions, err := s.QueryDecisionsByTwin(ctx, twinID)
	if err != nil {
		return "", err
	}

	count := len(decisions)
	if count == 0 {
		return fmt.Sprintf("Stats for twin %s: count=0", twinID), nil
	}

	lastID := ""
	lastAt := ""
	for _, d := range decisions {
		// RFC3339Nano timestamps compare lexicographically
		if d.SubmittedAt > lastAt {
			lastAt = d.SubmittedAt
			lastID = d.ID
		}
	}

	return fmt.Sprintf("Stats for twin %s: count=%d, last_id=%s, last_submitted_at=%s", twinID, count, lastID, lastAt), nil
}

func main() {
	cc, err := contractapi.NewChaincode(&SmartContract{})
	if err != nil {
		fmt.Printf("Error creating decision chaincode: %v", err)
		return
	}
	if err := cc.Start(); err != nil {
		fmt.Printf("Error starting decision chaincode: %v", err)
	}
}

