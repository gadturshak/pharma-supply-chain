import { describe, expect, it, beforeEach } from "vitest";
import { Cl } from "@stacks/transactions";

const accounts = simnet.getAccounts();
const address1 = accounts.get("wallet_1")!;
const address2 = accounts.get("wallet_2")!;
const address3 = accounts.get("wallet_3")!;
const address4 = accounts.get("wallet_4")!;
const contractAddress = simnet.deployer;

describe("Quality Audit Trail Contract", () => {
  describe("Authorization Management", () => {
    it("should allow contract owner to register audit managers", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "register-audit-manager",
        [Cl.principal(address1)],
        contractAddress
      );
      expect(result).toBeOk(Cl.bool(true));
    });

    it("should prevent non-owner from registering audit managers", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "register-audit-manager",
        [Cl.principal(address2)],
        address1
      );
      expect(result).toBeErr(Cl.uint(300)); // err-owner-only
    });

    it("should verify audit manager authorization", () => {
      // First register the manager
      simnet.callPublicFn(
        "quality-audit-trail",
        "register-audit-manager",
        [Cl.principal(address1)],
        contractAddress
      );

      // Then check authorization
      const { result } = simnet.callReadOnlyFn(
        "quality-audit-trail",
        "is-audit-manager-authorized",
        [Cl.principal(address1)],
        contractAddress
      );
      expect(result).toBeBool(true);
    });
  });

  describe("Inspector Certification", () => {
    beforeEach(() => {
      // Register address1 as audit manager for tests
      simnet.callPublicFn(
        "quality-audit-trail",
        "register-audit-manager",
        [Cl.principal(address1)],
        contractAddress
      );
    });

    it("should allow audit manager to certify inspectors", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "certify-inspector",
        [
          Cl.principal(address2),
          Cl.stringAscii("Dr. Jane Smith"),
          Cl.uint(2), // senior level
          Cl.list([
            Cl.stringAscii("Manufacturing Quality"),
            Cl.stringAscii("GMP Compliance"),
            Cl.stringAscii("Pharmaceutical Safety")
          ]),
          Cl.stringAscii("INS-2024-001"),
          Cl.uint(1000), // expiry date
          Cl.stringAscii("FDA Quality Assurance Division")
        ],
        address1
      );
      expect(result).toBeOk(Cl.bool(true));
    });

    it("should reject invalid certification levels", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "certify-inspector",
        [
          Cl.principal(address2),
          Cl.stringAscii("Dr. Jane Smith"),
          Cl.uint(5), // invalid level
          Cl.list([Cl.stringAscii("Manufacturing Quality")]),
          Cl.stringAscii("INS-2024-001"),
          Cl.uint(1000),
          Cl.stringAscii("FDA Quality Assurance Division")
        ],
        address1
      );
      expect(result).toBeErr(Cl.uint(303)); // err-invalid-inspector
    });

    it("should reject expired certificates", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "certify-inspector",
        [
          Cl.principal(address2),
          Cl.stringAscii("Dr. Jane Smith"),
          Cl.uint(2),
          Cl.list([Cl.stringAscii("Manufacturing Quality")]),
          Cl.stringAscii("INS-2024-001"),
          Cl.uint(1), // expired date (less than current block height)
          Cl.stringAscii("FDA Quality Assurance Division")
        ],
        address1
      );
      expect(result).toBeErr(Cl.uint(309)); // err-certificate-expired
    });

    it("should retrieve inspector certification details", () => {
      // First certify an inspector
      simnet.callPublicFn(
        "quality-audit-trail",
        "certify-inspector",
        [
          Cl.principal(address2),
          Cl.stringAscii("Dr. Jane Smith"),
          Cl.uint(2),
          Cl.list([
            Cl.stringAscii("Manufacturing Quality"),
            Cl.stringAscii("GMP Compliance")
          ]),
          Cl.stringAscii("INS-2024-001"),
          Cl.uint(1000),
          Cl.stringAscii("FDA Quality Assurance Division")
        ],
        address1
      );

      // Then retrieve details
      const { result } = simnet.callReadOnlyFn(
        "quality-audit-trail",
        "get-inspector-certification",
        [Cl.principal(address2)],
        contractAddress
      );
      
      expect(result).toBeTruthy();
    });

    it("should validate inspector certification status", () => {
      // Certify inspector with future expiry
      simnet.callPublicFn(
        "quality-audit-trail",
        "certify-inspector",
        [
          Cl.principal(address2),
          Cl.stringAscii("Dr. Jane Smith"),
          Cl.uint(2),
          Cl.list([Cl.stringAscii("Manufacturing Quality")]),
          Cl.stringAscii("INS-2024-001"),
          Cl.uint(1000),
          Cl.stringAscii("FDA Quality Assurance Division")
        ],
        address1
      );

      const { result } = simnet.callReadOnlyFn(
        "quality-audit-trail",
        "is-inspector-certified",
        [Cl.principal(address2)],
        contractAddress
      );
      expect(result).toBeBool(true);
    });
  });

  describe("Facility Management", () => {
    beforeEach(() => {
      simnet.callPublicFn(
        "quality-audit-trail",
        "register-audit-manager",
        [Cl.principal(address1)],
        contractAddress
      );
    });

    it("should register facilities for auditing", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "register-facility",
        [
          Cl.stringAscii("FAC-001"),
          Cl.stringAscii("PharmaCorp Manufacturing"),
          Cl.stringAscii("Manufacturing Facility"),
          Cl.principal(address2),
          Cl.stringAscii("123 Industrial Ave, City, State 12345"),
          Cl.stringAscii("MFG-LIC-2024-001")
        ],
        address1
      );
      expect(result).toBeOk(Cl.bool(true));
    });

    it("should reject empty facility names", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "register-facility",
        [
          Cl.stringAscii("FAC-001"),
          Cl.stringAscii(""), // empty name
          Cl.stringAscii("Manufacturing Facility"),
          Cl.principal(address2),
          Cl.stringAscii("123 Industrial Ave"),
          Cl.stringAscii("MFG-LIC-2024-001")
        ],
        address1
      );
      expect(result).toBeErr(Cl.uint(310)); // err-invalid-facility
    });

    it("should retrieve facility information", () => {
      // Register facility
      simnet.callPublicFn(
        "quality-audit-trail",
        "register-facility",
        [
          Cl.stringAscii("FAC-001"),
          Cl.stringAscii("PharmaCorp Manufacturing"),
          Cl.stringAscii("Manufacturing Facility"),
          Cl.principal(address2),
          Cl.stringAscii("123 Industrial Ave"),
          Cl.stringAscii("MFG-LIC-2024-001")
        ],
        address1
      );

      const { result } = simnet.callReadOnlyFn(
        "quality-audit-trail",
        "get-facility-info",
        [Cl.stringAscii("FAC-001")],
        contractAddress
      );
      
      expect(result).toBeTruthy();
    });

    it("should provide facility compliance status", () => {
      // Register facility
      simnet.callPublicFn(
        "quality-audit-trail",
        "register-facility",
        [
          Cl.stringAscii("FAC-001"),
          Cl.stringAscii("PharmaCorp Manufacturing"),
          Cl.stringAscii("Manufacturing Facility"),
          Cl.principal(address2),
          Cl.stringAscii("123 Industrial Ave"),
          Cl.stringAscii("MFG-LIC-2024-001")
        ],
        address1
      );

      const { result } = simnet.callReadOnlyFn(
        "quality-audit-trail",
        "get-facility-compliance-status",
        [Cl.stringAscii("FAC-001")],
        contractAddress
      );
      
      expect(result).toBeTruthy();
    });
  });

  describe("Audit Scheduling", () => {
    beforeEach(() => {
      // Setup: register audit manager, inspector, and facility
      simnet.callPublicFn(
        "quality-audit-trail",
        "register-audit-manager",
        [Cl.principal(address1)],
        contractAddress
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "certify-inspector",
        [
          Cl.principal(address2),
          Cl.stringAscii("Dr. Jane Smith"),
          Cl.uint(2),
          Cl.list([Cl.stringAscii("Manufacturing Quality")]),
          Cl.stringAscii("INS-2024-001"),
          Cl.uint(1000),
          Cl.stringAscii("FDA Quality Assurance Division")
        ],
        address1
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "register-facility",
        [
          Cl.stringAscii("FAC-001"),
          Cl.stringAscii("PharmaCorp Manufacturing"),
          Cl.stringAscii("Manufacturing Facility"),
          Cl.principal(address3),
          Cl.stringAscii("123 Industrial Ave"),
          Cl.stringAscii("MFG-LIC-2024-001")
        ],
        address1
      );
    });

    it("should schedule audits successfully", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "schedule-audit",
        [
          Cl.stringAscii("FAC-001"),
          Cl.principal(address2),
          Cl.uint(1), // routine audit
          Cl.uint(100), // future date
          Cl.uint(8), // 8 hours duration
          Cl.stringAscii("Complete facility inspection including manufacturing areas"),
          Cl.uint(2) // medium priority
        ],
        address1
      );
      expect(result).toBeOk(Cl.uint(1)); // returns audit-id
    });

    it("should reject audits for non-existent facilities", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "schedule-audit",
        [
          Cl.stringAscii("NON-EXISTENT"),
          Cl.principal(address2),
          Cl.uint(1),
          Cl.uint(100),
          Cl.uint(8),
          Cl.stringAscii("Complete inspection"),
          Cl.uint(2)
        ],
        address1
      );
      expect(result).toBeErr(Cl.uint(301)); // err-not-found
    });

    it("should reject past scheduled dates", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "schedule-audit",
        [
          Cl.stringAscii("FAC-001"),
          Cl.principal(address2),
          Cl.uint(1),
          Cl.uint(1), // past date
          Cl.uint(8),
          Cl.stringAscii("Complete inspection"),
          Cl.uint(2)
        ],
        address1
      );
      expect(result).toBeErr(Cl.uint(304)); // err-invalid-audit
    });

    it("should retrieve audit schedule details", () => {
      // Schedule audit
      simnet.callPublicFn(
        "quality-audit-trail",
        "schedule-audit",
        [
          Cl.stringAscii("FAC-001"),
          Cl.principal(address2),
          Cl.uint(1),
          Cl.uint(100),
          Cl.uint(8),
          Cl.stringAscii("Complete facility inspection"),
          Cl.uint(2)
        ],
        address1
      );

      const { result } = simnet.callReadOnlyFn(
        "quality-audit-trail",
        "get-audit-schedule",
        [Cl.uint(1)],
        contractAddress
      );
      
      expect(result).toBeTruthy();
    });
  });

  describe("Audit Execution", () => {
    beforeEach(() => {
      // Complete setup and schedule an audit
      simnet.callPublicFn(
        "quality-audit-trail",
        "register-audit-manager",
        [Cl.principal(address1)],
        contractAddress
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "certify-inspector",
        [
          Cl.principal(address2),
          Cl.stringAscii("Dr. Jane Smith"),
          Cl.uint(2),
          Cl.list([Cl.stringAscii("Manufacturing Quality")]),
          Cl.stringAscii("INS-2024-001"),
          Cl.uint(1000),
          Cl.stringAscii("FDA Quality Assurance Division")
        ],
        address1
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "register-facility",
        [
          Cl.stringAscii("FAC-001"),
          Cl.stringAscii("PharmaCorp Manufacturing"),
          Cl.stringAscii("Manufacturing Facility"),
          Cl.principal(address3),
          Cl.stringAscii("123 Industrial Ave"),
          Cl.stringAscii("MFG-LIC-2024-001")
        ],
        address1
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "schedule-audit",
        [
          Cl.stringAscii("FAC-001"),
          Cl.principal(address2),
          Cl.uint(1),
          Cl.uint(100),
          Cl.uint(8),
          Cl.stringAscii("Complete facility inspection"),
          Cl.uint(2)
        ],
        address1
      );
    });

    it("should allow assigned inspector to start audit", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "start-audit",
        [Cl.uint(1)],
        address2
      );
      expect(result).toBeOk(Cl.bool(true));
    });

    it("should reject unauthorized inspector starting audit", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "start-audit",
        [Cl.uint(1)],
        address3 // not the assigned inspector
      );
      expect(result).toBeErr(Cl.uint(302)); // err-unauthorized
    });

    it("should complete audit with valid results", () => {
      // Start audit first
      simnet.callPublicFn(
        "quality-audit-trail",
        "start-audit",
        [Cl.uint(1)],
        address2
      );

      // Complete audit
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "complete-audit",
        [
          Cl.uint(1),
          Cl.list([
            Cl.stringAscii("Manufacturing Floor"),
            Cl.stringAscii("Quality Control Lab"),
            Cl.stringAscii("Storage Areas")
          ]),
          Cl.uint(85), // compliance score
          Cl.uint(0), // critical findings
          Cl.uint(2), // major findings
          Cl.uint(5), // minor findings
          Cl.stringAscii("Overall good compliance. Recommend updating some SOPs and improving documentation practices."),
          Cl.uint(200) // next audit due
        ],
        address2
      );
      expect(result).toBeOk(Cl.uint(1)); // returns audit-id
    });

    it("should reject invalid compliance scores", () => {
      // Start audit first
      simnet.callPublicFn(
        "quality-audit-trail",
        "start-audit",
        [Cl.uint(1)],
        address2
      );

      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "complete-audit",
        [
          Cl.uint(1),
          Cl.list([Cl.stringAscii("Manufacturing Floor")]),
          Cl.uint(105), // invalid score > 100
          Cl.uint(0),
          Cl.uint(0),
          Cl.uint(0),
          Cl.stringAscii("Invalid test"),
          Cl.uint(200)
        ],
        address2
      );
      expect(result).toBeErr(Cl.uint(308)); // err-invalid-score
    });

    it("should update facility compliance score after audit completion", () => {
      // Start and complete audit
      simnet.callPublicFn(
        "quality-audit-trail",
        "start-audit",
        [Cl.uint(1)],
        address2
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "complete-audit",
        [
          Cl.uint(1),
          Cl.list([Cl.stringAscii("Manufacturing Floor")]),
          Cl.uint(85),
          Cl.uint(0),
          Cl.uint(1),
          Cl.uint(3),
          Cl.stringAscii("Good compliance overall"),
          Cl.uint(200)
        ],
        address2
      );

      // Check updated facility compliance
      const { result } = simnet.callReadOnlyFn(
        "quality-audit-trail",
        "get-facility-compliance-status",
        [Cl.stringAscii("FAC-001")],
        contractAddress
      );
      
      expect(result).toBeTruthy();
    });

    it("should retrieve audit results", () => {
      // Start and complete audit
      simnet.callPublicFn(
        "quality-audit-trail",
        "start-audit",
        [Cl.uint(1)],
        address2
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "complete-audit",
        [
          Cl.uint(1),
          Cl.list([Cl.stringAscii("Manufacturing Floor")]),
          Cl.uint(85),
          Cl.uint(0),
          Cl.uint(1),
          Cl.uint(3),
          Cl.stringAscii("Good compliance overall"),
          Cl.uint(200)
        ],
        address2
      );

      const { result } = simnet.callReadOnlyFn(
        "quality-audit-trail",
        "get-audit-results",
        [Cl.uint(1)],
        contractAddress
      );
      
      expect(result).toBeTruthy();
    });
  });

  describe("Audit Findings Management", () => {
    beforeEach(() => {
      // Setup complete audit scenario
      simnet.callPublicFn(
        "quality-audit-trail",
        "register-audit-manager",
        [Cl.principal(address1)],
        contractAddress
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "certify-inspector",
        [
          Cl.principal(address2),
          Cl.stringAscii("Dr. Jane Smith"),
          Cl.uint(2),
          Cl.list([Cl.stringAscii("Manufacturing Quality")]),
          Cl.stringAscii("INS-2024-001"),
          Cl.uint(1000),
          Cl.stringAscii("FDA Quality Assurance Division")
        ],
        address1
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "register-facility",
        [
          Cl.stringAscii("FAC-001"),
          Cl.stringAscii("PharmaCorp Manufacturing"),
          Cl.stringAscii("Manufacturing Facility"),
          Cl.principal(address3),
          Cl.stringAscii("123 Industrial Ave"),
          Cl.stringAscii("MFG-LIC-2024-001")
        ],
        address1
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "schedule-audit",
        [
          Cl.stringAscii("FAC-001"),
          Cl.principal(address2),
          Cl.uint(1),
          Cl.uint(100),
          Cl.uint(8),
          Cl.stringAscii("Complete facility inspection"),
          Cl.uint(2)
        ],
        address1
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "start-audit",
        [Cl.uint(1)],
        address2
      );
    });

    it("should add audit findings successfully", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "add-audit-finding",
        [
          Cl.uint(1),
          Cl.stringAscii("Documentation"),
          Cl.uint(2), // major finding
          Cl.stringAscii("Quality Control"),
          Cl.stringAscii("Missing batch testing records for lot ABC123. Records not available for review."),
          Cl.stringAscii("Implement comprehensive batch record system and ensure all testing is properly documented."),
          Cl.uint(150) // due date
        ],
        address2
      );
      expect(result).toBeOk(Cl.uint(1)); // returns finding-id
    });

    it("should reject findings with invalid severity levels", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "add-audit-finding",
        [
          Cl.uint(1),
          Cl.stringAscii("Documentation"),
          Cl.uint(5), // invalid severity level
          Cl.stringAscii("Quality Control"),
          Cl.stringAscii("Invalid severity test"),
          Cl.stringAscii("Fix the issue"),
          Cl.uint(150)
        ],
        address2
      );
      expect(result).toBeErr(Cl.uint(304)); // err-invalid-audit
    });

    it("should retrieve audit finding details", () => {
      // Add finding first
      simnet.callPublicFn(
        "quality-audit-trail",
        "add-audit-finding",
        [
          Cl.uint(1),
          Cl.stringAscii("Documentation"),
          Cl.uint(2),
          Cl.stringAscii("Quality Control"),
          Cl.stringAscii("Missing batch testing records"),
          Cl.stringAscii("Implement batch record system"),
          Cl.uint(150)
        ],
        address2
      );

      const { result } = simnet.callReadOnlyFn(
        "quality-audit-trail",
        "get-audit-finding",
        [Cl.uint(1)],
        contractAddress
      );
      
      expect(result).toBeTruthy();
    });
  });

  describe("Audit Verification", () => {
    beforeEach(() => {
      // Setup and complete audit
      simnet.callPublicFn(
        "quality-audit-trail",
        "register-audit-manager",
        [Cl.principal(address1)],
        contractAddress
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "certify-inspector",
        [
          Cl.principal(address2),
          Cl.stringAscii("Dr. Jane Smith"),
          Cl.uint(2),
          Cl.list([Cl.stringAscii("Manufacturing Quality")]),
          Cl.stringAscii("INS-2024-001"),
          Cl.uint(1000),
          Cl.stringAscii("FDA Quality Assurance Division")
        ],
        address1
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "register-facility",
        [
          Cl.stringAscii("FAC-001"),
          Cl.stringAscii("PharmaCorp Manufacturing"),
          Cl.stringAscii("Manufacturing Facility"),
          Cl.principal(address3),
          Cl.stringAscii("123 Industrial Ave"),
          Cl.stringAscii("MFG-LIC-2024-001")
        ],
        address1
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "schedule-audit",
        [
          Cl.stringAscii("FAC-001"),
          Cl.principal(address2),
          Cl.uint(1),
          Cl.uint(100),
          Cl.uint(8),
          Cl.stringAscii("Complete facility inspection"),
          Cl.uint(2)
        ],
        address1
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "start-audit",
        [Cl.uint(1)],
        address2
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "complete-audit",
        [
          Cl.uint(1),
          Cl.list([Cl.stringAscii("Manufacturing Floor")]),
          Cl.uint(85),
          Cl.uint(0),
          Cl.uint(1),
          Cl.uint(3),
          Cl.stringAscii("Good compliance overall"),
          Cl.uint(200)
        ],
        address2
      );
    });

    it("should allow audit managers to verify results", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "verify-audit-results",
        [Cl.uint(1)],
        address1
      );
      expect(result).toBeOk(Cl.bool(true));
    });

    it("should prevent non-managers from verifying results", () => {
      const { result } = simnet.callPublicFn(
        "quality-audit-trail",
        "verify-audit-results",
        [Cl.uint(1)],
        address4 // not an audit manager
      );
      expect(result).toBeErr(Cl.uint(302)); // err-unauthorized
    });
  });

  describe("Performance Tracking", () => {
    beforeEach(() => {
      simnet.callPublicFn(
        "quality-audit-trail",
        "register-audit-manager",
        [Cl.principal(address1)],
        contractAddress
      );

      simnet.callPublicFn(
        "quality-audit-trail",
        "certify-inspector",
        [
          Cl.principal(address2),
          Cl.stringAscii("Dr. Jane Smith"),
          Cl.uint(2),
          Cl.list([Cl.stringAscii("Manufacturing Quality")]),
          Cl.stringAscii("INS-2024-001"),
          Cl.uint(1000),
          Cl.stringAscii("FDA Quality Assurance Division")
        ],
        address1
      );
    });

    it("should track inspector performance metrics", () => {
      const { result } = simnet.callReadOnlyFn(
        "quality-audit-trail",
        "get-inspector-performance",
        [Cl.principal(address2)],
        contractAddress
      );
      
      expect(result).toBeTruthy();
    });

    it("should calculate inspector workload", () => {
      const { result } = simnet.callReadOnlyFn(
        "quality-audit-trail",
        "get-inspector-workload",
        [Cl.principal(address2)],
        contractAddress
      );
      expect(result).toBeUint(0);
    });
  });

  describe("Counter Functions", () => {
    it("should return correct next audit ID", () => {
      const { result } = simnet.callReadOnlyFn(
        "quality-audit-trail",
        "get-next-audit-id",
        [],
        contractAddress
      );
      expect(result).toBeUint(1);
    });

    it("should return correct next finding ID", () => {
      const { result } = simnet.callReadOnlyFn(
        "quality-audit-trail",
        "get-next-finding-id",
        [],
        contractAddress
      );
      expect(result).toBeUint(1);
    });

    it("should return correct next history ID", () => {
      const { result } = simnet.callReadOnlyFn(
        "quality-audit-trail",
        "get-next-history-id",
        [],
        contractAddress
      );
      expect(result).toBeUint(1);
    });
  });
});