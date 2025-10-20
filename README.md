# On-Chain Quality Assurance Protocol

A Stacks blockchain smart contract for managing Quality Assurance (QA) certificates as non-fungible tokens (NFTs) in the plastics and rubber manufacturing industry.

## Overview

This protocol enables certified inspectors to mint QA certificates for product batches, creating an immutable, transparent record of quality inspections on the blockchain. Each certificate is an NFT that can be transferred to buyers, providing verifiable proof of product quality and inspection history.

## Features

- ✅ **NFT-based Certificates** - Each QA certificate is a unique, transferable NFT
- 🔍 **Inspector Management** - Add, verify, and manage certified inspectors
- 📋 **Batch Tracking** - Link certificates to specific product batches
- 🔒 **Immutable Records** - Test results and inspection data stored on-chain
- 🎯 **SIP-009 Compliant** - Follows Stacks NFT standard for interoperability
- 🛡️ **Access Control** - Role-based permissions for contract operations

## Architecture

### Core Components

1. **Inspectors** - Certified professionals authorized to mint QA certificates
2. **QA Certificates** - NFTs representing quality inspection results
3. **Certificate Metadata** - Detailed information about inspections and test results

### Data Structures

#### Inspector
```clarity
{
  id: uint,
  inspector-principal: principal,
  name: (string-ascii 64),
  is-active: bool
}
```

#### Certificate Metadata
```clarity
{
  batch-id: (string-ascii 40),
  product-type: (string-ascii 32),
  inspection-date: uint,
  test-results-hash: (buff 32),
  inspector-id: uint
}
```

## Contract Functions

### Admin Functions

#### `add-inspector`
Adds a new certified inspector to the system.

**Parameters:**
- `new-inspector-principal` (principal) - Wallet address of the inspector
- `name` (string-ascii 64) - Inspector's name

**Access:** Contract owner only

**Returns:** Inspector ID on success

**Example:**
```clarity
(contract-call? .quality-assurance-protocol add-inspector 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM "John Smith")
```

#### `set-inspector-active-status`
Activates or deactivates an inspector.

**Parameters:**
- `inspector-id` (uint) - ID of the inspector
- `is-active` (bool) - New active status

**Access:** Contract owner only

**Returns:** `true` on success

### Core Functions

#### `mint-qa-certificate`
Mints a new QA certificate NFT for a product batch.

**Parameters:**
- `manufacturer` (principal) - Initial owner of the certificate
- `batch-id` (string-ascii 40) - Unique batch identifier
- `product-type` (string-ascii 32) - Type of product (e.g., "RubberGasket-X500")
- `test-results-hash` (buff 32) - Hash of detailed test results document

**Access:** Active certified inspectors only

**Returns:** Certificate ID on success

**Example:**
```clarity
(contract-call? .quality-assurance-protocol mint-qa-certificate 
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
  "BATCH-2025-001"
  "RubberGasket-X500"
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)
```

#### `transfer`
Transfers a QA certificate NFT to a new owner (SIP-009 standard).

**Parameters:**
- `token-id` (uint) - Certificate ID
- `sender` (principal) - Current owner
- `recipient` (principal) - New owner

**Access:** Current owner only

**Returns:** `true` on success

### Read-Only Functions

#### `get-certificate-details`
Retrieves complete metadata for a certificate.

**Parameters:**
- `cert-id` (uint) - Certificate ID

**Returns:** Certificate metadata or `none`

#### `get-inspector-details`
Retrieves complete information about an inspector.

**Parameters:**
- `inspector-id` (uint) - Inspector ID

**Returns:** Inspector data or `none`

#### `get-inspector-id`
Gets the inspector ID for a given principal.

**Parameters:**
- `inspector-principal` (principal) - Inspector's wallet address

**Returns:** Inspector ID or `none`

#### `verify-certificate`
Verifies certificate authenticity and returns all related information.

**Parameters:**
- `cert-id` (uint) - Certificate ID

**Returns:** Certificate, inspector, and owner information

**Example Response:**
```clarity
{
  certificate: {...},
  inspector: {...},
  owner: (some 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
}
```

#### `certificate-exists`
Checks if a certificate exists.

**Parameters:**
- `cert-id` (uint) - Certificate ID

**Returns:** `true` if exists, `false` otherwise

#### `get-last-token-id`
Returns the most recently minted certificate ID.

**Returns:** Last token ID

#### `get-owner`
Returns the current owner of a certificate.

**Parameters:**
- `token-id` (uint) - Certificate ID

**Returns:** Owner principal or `none`

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR_UNAUTHORIZED` | Caller lacks required permissions |
| u101 | `ERR_INSPECTOR_NOT_FOUND` | Inspector ID doesn't exist |
| u102 | `ERR_INSPECTOR_ALREADY_EXISTS` | Inspector principal already registered |
| u103 | `ERR_CERTIFICATE_NOT_FOUND` | Certificate ID doesn't exist |
| u104 | `ERR_INVALID_BATCH_ID` | Batch ID is empty or invalid |
| u105 | `ERR_INSPECTOR_DEACTIVATED` | Inspector is not currently active |
| u106 | `ERR_NOT_OWNER` | Caller is not the certificate owner |

## Events

The contract emits events for key operations:

### QA Certificate Minted
```clarity
{
  event: "qa-certificate-minted",
  certificate-id: uint,
  manufacturer: principal,
  batch-id: string,
  inspector-id: uint
}
```

### QA Certificate Transferred
```clarity
{
  event: "qa-certificate-transferred",
  token-id: uint,
  sender: principal,
  recipient: recipient
}
```

## Workflow Example

### 1. Setup Phase (Contract Owner)
```clarity
;; Add inspector
(contract-call? .quality-assurance-protocol add-inspector 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM 
  "Quality Labs Inc")
```

### 2. Inspection Phase (Inspector)
```clarity
;; Mint certificate after inspection
(contract-call? .quality-assurance-protocol mint-qa-certificate
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; manufacturer
  "BATCH-2025-001"                               ;; batch-id
  "RubberGasket-X500"                            ;; product-type
  0xabcd...ef)                                   ;; test-results-hash
```

### 3. Verification Phase (Anyone)
```clarity
;; Verify certificate authenticity
(contract-call? .quality-assurance-protocol verify-certificate u1)

;; Check certificate details
(contract-call? .quality-assurance-protocol get-certificate-details u1)
```

### 4. Transfer Phase (Manufacturer/Owner)
```clarity
;; Transfer to buyer
(contract-call? .quality-assurance-protocol transfer
  u1                                             ;; certificate-id
  tx-sender                                      ;; current owner
  'ST3NBRSFKX28FQ2ZJ1MAKX58HKHSDGNV5N7R21XCP) ;; buyer
```

## Security Considerations

- **Access Control**: Only the contract owner can add/modify inspectors
- **Active Inspectors**: Only active inspectors can mint certificates
- **Owner Verification**: Certificate transfers require sender to be current owner
- **Immutability**: Certificate data cannot be modified after minting
- **Hash Integrity**: Test results stored as cryptographic hash for tamper-proof verification

## Testing with Clarinet

### Prerequisites
- Clarinet 0.31.1 or compatible version

### Run Tests
```bash
# Check contract syntax and types
clarinet check

# Run unit tests (create test file first)
clarinet test

# Open console for interactive testing
clarinet console
```

### Example Test Commands (in Clarinet console)
```clarity
;; Deploy contract
(contract-call? .quality-assurance-protocol add-inspector tx-sender "Test Inspector")

;; Mint certificate
(contract-call? .quality-assurance-protocol mint-qa-certificate 
  tx-sender "TEST-001" "TestProduct" 0x1111111111111111111111111111111111111111111111111111111111111111)

;; Verify certificate
(contract-call? .quality-assurance-protocol verify-certificate u1)
```

## Integration Guide

### For Manufacturers
1. Request QA inspection from certified inspector
2. Receive certificate NFT in your wallet after inspection
3. Transfer certificate to buyers as proof of quality

### For Buyers
1. Verify certificate authenticity using `verify-certificate`
2. Check inspector credentials and inspection date
3. Verify test results hash against provided documentation
4. Accept certificate transfer during purchase

### For Inspectors
1. Complete quality inspection following industry standards
2. Hash detailed test results document
3. Mint certificate NFT using `mint-qa-certificate`
4. Provide original test results to manufacturer off-chain

## Use Cases

- **Supply Chain Transparency** - Track quality across the supply chain
- **Compliance Documentation** - Immutable proof for regulatory compliance
- **Product Authentication** - Verify genuine products with valid QA certificates
- **Audit Trail** - Complete history of inspections and transfers
- **Insurance Claims** - Verifiable quality records for claims processing

## Future Enhancements

- [ ] Batch certificate expiration dates
- [ ] Multi-signature approval for critical certificates
- [ ] Integration with IPFS for detailed test results storage
- [ ] Certificate revocation mechanism
- [ ] Automated testing schedule reminders
- [ ] Inspector reputation scoring system

## License

This contract is provided as-is for use in quality assurance applications.

## Contributing

Contributions are welcome! Please ensure all changes pass `clarinet check` before submitting.

## Support

For issues or questions:
- Review the error codes section
- Check the examples in this README
- Test in Clarinet console before mainnet deployment

---

**Version:** 1.0.0  
**Clarinet Compatibility:** 0.31.1  
**SIP-009 Compliant:** Yes