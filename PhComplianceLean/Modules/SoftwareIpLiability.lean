import PhComplianceLean.Model

/-!
  Issue #17 — Software copyright, trademark guardrails and POS disclaimer limits.
  Tier 2: Formal Rule Proof (internal model consistency only). Not legal or tax advice.
  Tier 1 independent IBP counsel / PRC CPA review pending. See SOURCES.md for authorities.
  No inference of authorship, valid registration, criminal guilt or government clearance.
-/
namespace PhComplianceLean.Modules.SoftwareIpLiability

/-- The legal rules, unresolved judgments and synthetic inputs are separate. Dates are
    stated effectivities (original IP Code §241, Rule 1406 and TRAIN §87), not signing dates. -/
inductive IpRule where
  | originalProgram | employeeDuty | paidCommission | writtenTransfer
  | registration | earlierMark | symbolBar | flagUse
  | dauPeriods | dauProcedure | salesSuppression | privateWaiver
  | professionalReview | syntheticInputs
  deriving DecidableEq, Repr

def IpRule.sourceAnchor : IpRule → SourceAnchor
  | .originalProgram | .employeeDuty | .paidCommission =>
    ⟨"CIT-RA-8293-SOFTWARE", .lawRegulator, some "1998-01-01", .unreviewed⟩
  | .writtenTransfer => ⟨"CIT-RA-10372-8-9", .lawRegulator, none, .unreviewed⟩
  | .registration | .earlierMark | .symbolBar =>
    ⟨"CIT-RA-8293-MARKS", .lawRegulator, some "1998-01-01", .unreviewed⟩
  | .flagUse => ⟨"CIT-RA-8491-FLAG", .lawRegulator, none, .unreviewed⟩
  | .dauPeriods => ⟨"CIT-RA-8293-DAU", .lawRegulator, some "1998-01-01", .unreviewed⟩
  | .dauProcedure => ⟨"CIT-IPOPHL-MC-2023-001", .lawRegulator, some "2023-02-14", .unreviewed⟩
  | .salesSuppression => ⟨"CIT-TRAIN-79-264B", .lawRegulator, some "2018-01-01", .unreviewed⟩
  | .privateWaiver => ⟨"CIT-RA-386-6-1306-2034", .lawRegulator, none, .unreviewed⟩
  | .professionalReview => ⟨"CIT-SOFTWARE-IP-REVIEW-U", .unresolved, none, .unreviewed⟩
  | .syntheticInputs => ⟨"CIT-SOFTWARE-IP-FIXTURES-A", .syntheticAssume, none, .unreviewed⟩

/-! ### Original programs and initial ownership (IP Code §§171.1, 172, 178, 180–181) -/

inductive Authorship where
  | originalSingleHuman | aiAssisted | unknown
  deriving DecidableEq, Repr

inductive ProtectionQuestion where
  | programCopyright | computerImplementedPatentability
  deriving DecidableEq, Repr

inductive ProtectionResult where
  | copyrightFromCreation | unknown
  deriving DecidableEq, Repr

/-- §172.1(n) and §172.2 do not answer a patent question under §§21–22. -/
def softwareProtection : ProtectionQuestion → Authorship → ProtectionResult
  | .programCopyright, .originalSingleHuman => .copyrightFromCreation
  | _, _ => .unknown

inductive CommissionPayment where
  | paidInvoice | otherConfirmedPayment | unpaid | unknown
  deriving DecidableEq, Repr

def CommissionPayment.confirmed : CommissionPayment → Bool
  | .paidInvoice | .otherConfirmedPayment => true
  | .unpaid | .unknown => false

/-- Only an agreed writing transferring the modeled economic rights to the commissioner
    counts as a transfer. A bare invoice evidences payment, not the terms of a transfer. -/
inductive IpAssignmentState where
  | noContraryWriting | licenseOnly | agreedWrittenTransfer | partialOrUnclear
  deriving DecidableEq, Repr

inductive EmployeeTerms where
  | noContraryAgreement | expressToCreator | impliedToCreator | unknown
  deriving DecidableEq, Repr

/-- The nonemployee branch requires a work made pursuant to the commission. Employee
    branches concern initial allocation in the course of employment, not later assignments. -/
inductive SoftwareOrigin where
  | ownAccount
  | commissionedNonemployee (payment : CommissionPayment) (terms : IpAssignmentState)
  | regularDuty (terms : EmployeeTerms)
  | outsideRegularDuty (usedEmployerResources : Bool)
  | disputedDuty | unknown
  deriving DecidableEq, Repr

inductive CopyrightHolder where
  | creator | commissioner | employer | unknown
  deriving DecidableEq, Repr

inductive CommissionedWorkOwner where
  | commissioner | notACommission | unknown
  deriving DecidableEq, Repr

structure SoftwareOwnership where
  work : CommissionedWorkOwner
  copyright : CopyrightHolder
  deriving DecidableEq, Repr

/-- §178.4 separates ownership of the commissioned work from copyright. No conclusion
    about moral rights, joint authors, disputed writings or later transfers. -/
def softwareOwnership (a : Authorship) (origin : SoftwareOrigin) : SoftwareOwnership :=
  match softwareProtection .programCopyright a with
  | .unknown => ⟨.unknown, .unknown⟩
  | .copyrightFromCreation =>
    match origin with
    | .commissionedNonemployee payment terms =>
      if payment.confirmed then
        ⟨.commissioner, match terms with
          | .noContraryWriting | .licenseOnly => .creator
          | .agreedWrittenTransfer => .commissioner
          | .partialOrUnclear => .unknown⟩
      else ⟨.unknown, .unknown⟩
    | .regularDuty terms =>
      ⟨.notACommission, match terms with
        | .noContraryAgreement => .employer
        | .expressToCreator | .impliedToCreator => .creator
        | .unknown => .unknown⟩
    | .outsideRegularDuty _ | .ownAccount => ⟨.notACommission, .creator⟩
    | .disputedDuty | .unknown => ⟨.unknown, .unknown⟩

theorem commissionedSoftware_withoutWrittenAssignment_creatorRetainsCopyright
    (p : CommissionPayment) (t : IpAssignmentState) (paid : p.confirmed = true)
    (noTransfer : t = .noContraryWriting ∨ t = .licenseOnly) :
    softwareOwnership .originalSingleHuman (.commissionedNonemployee p t) =
      ⟨.commissioner, .creator⟩ := by
  rcases noTransfer with rfl | rfl <;> simp [softwareOwnership, softwareProtection, paid]

theorem paidCommission_agreedWrittenTransfer_changesCopyright
    (p : CommissionPayment) (paid : p.confirmed = true) :
    softwareOwnership .originalSingleHuman (.commissionedNonemployee p .agreedWrittenTransfer) =
      ⟨.commissioner, .commissioner⟩ := by
  simp [softwareOwnership, softwareProtection, paid]

theorem employeeAllocation_respectsDutiesAndContraryAgreement
    (resources : Bool) (t : EmployeeTerms) (contrary : t = .expressToCreator ∨ t = .impliedToCreator) :
    (softwareOwnership .originalSingleHuman (.regularDuty .noContraryAgreement)).copyright = .employer ∧
    (softwareOwnership .originalSingleHuman (.regularDuty t)).copyright = .creator ∧
    (softwareOwnership .originalSingleHuman (.outsideRegularDuty resources)).copyright = .creator := by
  rcases contrary with rfl | rfl <;> exact ⟨rfl, rfl, rfl⟩

theorem aiAuthorship_disputedDuty_andPatentability_returnUnknown
    (a : Authorship) (o : SoftwareOrigin) :
    (softwareOwnership .aiAssisted o).copyright = .unknown ∧
    (softwareOwnership a .disputedDuty).copyright = .unknown ∧
    softwareProtection .computerImplementedPatentability a = .unknown := by
  cases a <;> exact ⟨rfl, rfl, rfl⟩

/-! ### Registration is not filing (IP Code §§122, 123.1(b), (d)) -/

/-- Confirmed §123.1(b) findings, including simulations. Stylization in doubt is unknown. -/
inductive SymbolFinding where
  | phFlag | phCoatOfArms | confirmedSimulation | noneIdentified | unknown
  deriving DecidableEq, Repr

/-- Identity here means another proprietor's identical mark for the same or closely
    related goods or services. Similarity/confusion is not decided by this screen. -/
inductive PriorMark where
  | identicalEarlierFilingOrPriority | identicalRegistered | confusionAtIssue | noneIdentified | unknown
  deriving DecidableEq, Repr

structure TrademarkCandidate where
  symbol : SymbolFinding
  prior : PriorMark
  deriving DecidableEq, Repr

inductive MarkScreen where
  | barredSymbol | earlierConflict | noBarIdentified | unknown
  deriving DecidableEq, Repr

inductive FlagUseScreen where
  | prohibited | noFlagIdentified | unknown
  deriving DecidableEq, Repr

/-- R.A. 8491 §34(c)(6) addresses use of the flag as a trademark. §41 describes the
    coat of arms; its registration bar comes from the IP Code, not the flag-use clause. -/
def flagTrademarkUse (c : TrademarkCandidate) : FlagUseScreen :=
  match c.symbol with
  | .phFlag => .prohibited
  | .phCoatOfArms | .noneIdentified => .noFlagIdentified
  | .confirmedSimulation | .unknown => .unknown

def registrabilityGuardrail (c : TrademarkCandidate) : MarkScreen :=
  match c.symbol with
  | .phFlag | .phCoatOfArms | .confirmedSimulation => .barredSymbol
  | .unknown => .unknown
  | .noneIdentified =>
    match c.prior with
    | .identicalEarlierFilingOrPriority | .identicalRegistered => .earlierConflict
    | .confusionAtIssue | .unknown => .unknown
    | .noneIdentified => .noBarIdentified

/-- Ordinal calendar-month offsets from a common synthetic origin, not dates. A valid
    registration must be independently supplied; it is never inferred from priority. -/
inductive MarkRecord where
  | unfiled | filingOnly (filingMonth : Nat)
  | validRegistration (filingMonth registrationMonth : Nat)
  | unknown
  deriving DecidableEq, Repr

inductive RegistrationBasis where
  | validRegistrationReported | notEstablished | unknown
  deriving DecidableEq, Repr

def registrationBasis (c : TrademarkCandidate) (record : MarkRecord) : RegistrationBasis :=
  match registrabilityGuardrail c with
  | .barredSymbol | .earlierConflict => .notEstablished
  | .unknown => .unknown
  | .noBarIdentified =>
    match record with
    | .validRegistration f r => if f ≤ r then .validRegistrationReported else .unknown
    | .filingOnly _ | .unfiled => .notEstablished
    | .unknown => .unknown

theorem markWithPhFlagOrCoatOfArms_failsRegistrabilityGuardrail
    (c : TrademarkCandidate) (h : c.symbol = .phFlag ∨ c.symbol = .phCoatOfArms) :
    registrabilityGuardrail c = .barredSymbol := by
  rcases h with h | h <;> simp [registrabilityGuardrail, h]

theorem filingAlone_neverEstablishesRegistration (c : TrademarkCandidate) (f : Nat) :
    registrationBasis c (.filingOnly f) ≠ .validRegistrationReported := by
  unfold registrationBasis
  cases registrabilityGuardrail c <;> simp

theorem validRegistrationReport_requiresClearScreenAndChronology
    (c : TrademarkCandidate) (f r : Nat) :
    registrationBasis c (.validRegistration f r) = .validRegistrationReported ↔
      registrabilityGuardrail c = .noBarIdentified ∧ f ≤ r := by
  cases h : registrabilityGuardrail c <;> simp [registrationBasis, h]

theorem earlierIdenticalFilingOrPriority_blocksRegistrationBasis (record : MarkRecord) :
    registrationBasis ⟨.noneIdentified, .identicalEarlierFilingOrPriority⟩ record = .notEstablished := by
  rfl

theorem likelihoodOfConfusion_requiresReview (record : MarkRecord) :
    registrationBasis ⟨.noneIdentified, .confusionAtIssue⟩ record = .unknown := by
  rfl

/-! ### Baseline declarations of actual use (DAU), not computation of exact due dates -/

/-- Review extensions, obstacles and declarations of non-use rather than assuming relief
    or forfeiture (IP Code §§145, 152.1; IPOPHL MC 2023-001 Rules 205, 211–213). -/
inductive DauTreatment where
  | ordinary | extension | obstacleOrNonUse | unknown
  deriving DecidableEq, Repr

inductive DauWindow where
  | requiredWithEvidence (opensMonth throughMonth : Nat)
  | notTriggered | unknown
  deriving DecidableEq, Repr

structure DauSchedule where
  initial : DauWindow
  subsequent : DauWindow
  deriving DecidableEq, Repr

/-- §§124.2 and 145; Rule 204(a)–(b). Each window has its own relief inquiry. The
    initial clock runs even for a pending application. Renewal periods are out of scope. -/
def dauSchedule (record : MarkRecord) (initial later : DauTreatment) : DauSchedule :=
  let window (t : DauTreatment) (start years : Nat) : DauWindow :=
    if t = .ordinary then .requiredWithEvidence start (start + years * 12) else .unknown
  match record with
  | .unfiled => ⟨.notTriggered, .notTriggered⟩
  | .filingOnly f => ⟨window initial f 3, .notTriggered⟩
  | .validRegistration f r =>
    if f ≤ r then ⟨window initial f 3, window later (r + 5 * 12) 1⟩
    else ⟨.unknown, .unknown⟩
  | .unknown => ⟨.unknown, .unknown⟩

theorem trademarkRegistration_requires3rdAnd5thYearDauDeadlines
    (filing registration : Nat) (chronology : filing ≤ registration) :
    dauSchedule (.validRegistration filing registration) .ordinary .ordinary =
      ⟨.requiredWithEvidence filing (filing + 36),
       .requiredWithEvidence (registration + 60) (registration + 72)⟩ := by
  simp [dauSchedule, chronology, Nat.add_assoc]

theorem pendingApplication_hasOnlyFilingClock (f : Nat) (later : DauTreatment) :
    dauSchedule (.filingOnly f) .ordinary later =
      ⟨.requiredWithEvidence f (f + 36), .notTriggered⟩ := by
  rfl

theorem nonUseOrObstacle_neverAssumesFifthYearCompliance (f r : Nat) (initial : DauTreatment) :
    (dauSchedule (.validRegistration f r) initial .obstacleOrNonUse).subsequent = .unknown := by
  by_cases h : f ≤ r <;> simp [dauSchedule, h]

/-! ### TRAIN §79 / NIRC §264-B; Civil Code Arts. 6, 1306 and 2034 -/

inductive PosAct where
  | purchase | use | possess | sell | offerToSell | install | transfer | update | upgrade
  | keep | maintain | other | unknown
  deriving DecidableEq, Repr

def PosAct.enumerated : PosAct → Bool
  | .purchase | .use | .possess | .sell | .offerToSell | .install | .transfer | .update
  | .upgrade | .keep | .maintain => true
  | .other | .unknown => false

inductive DeviceFinding where
  | designedFor | capableOf | neither | unknown
  deriving DecidableEq, Repr

def DeviceFinding.present : DeviceFinding → Bool
  | .designedFor | .capableOf => true
  | .neither | .unknown => false

/-- The second limb requires modification, hiding or deletion AND a ready means of
    access to those electronic sales records. Ordinary POS supply alone is not a finding. -/
structure PosFacts where
  act : PosAct
  suppressRequiredSalesRecordCreation : DeviceFinding
  modifyHideOrDeleteWithReadyAccess : DeviceFinding
  deriving DecidableEq, Repr

inductive PosExposure where
  | nonWaivablePublicExposure | noTriggerShown | unknown
  deriving DecidableEq, Repr

structure PosAssessment where
  exposure : PosExposure
  flagIneffectiveDisclaimer : Bool
  deriving DecidableEq, Repr

/-- Only the clause flag varies with the contract. This does not adjudicate liability,
    compute penalties or decide the validity of a private allocation of civil losses. -/
def posAssessment (p : PosFacts) (disclaimer : Bool) : PosAssessment :=
  let a := p.suppressRequiredSalesRecordCreation
  let b := p.modifyHideOrDeleteWithReadyAccess
  if p.act.enumerated && (a.present || b.present) then
    ⟨.nonWaivablePublicExposure, disclaimer⟩
  else if p.act = .unknown ∨ a = .unknown ∨ b = .unknown then ⟨.unknown, false⟩
  else ⟨.noTriggerShown, false⟩

theorem contractualDisclaimer_neverWaivesNirc264bPosLiability
    (p : PosFacts) (disclaimer : Bool) (act : p.act.enumerated = true)
    (device : p.suppressRequiredSalesRecordCreation.present = true ∨
              p.modifyHideOrDeleteWithReadyAccess.present = true) :
    posAssessment p disclaimer = ⟨.nonWaivablePublicExposure, disclaimer⟩ := by
  rcases device with h | h <;> simp [posAssessment, act, h]

theorem disclaimer_neverChangesExposure (p : PosFacts) :
    (posAssessment p true).exposure = (posAssessment p false).exposure := by
  unfold posAssessment
  dsimp only
  split <;> rfl

/-! ### Layer A: synthetic fail-closed checks -/

theorem neg_paidInvoiceAloneOrUnclearTerms_noCopyrightTransfer :
    softwareOwnership .originalSingleHuman (.commissionedNonemployee .paidInvoice .noContraryWriting) =
      ⟨.commissioner, .creator⟩ ∧
    (softwareOwnership .originalSingleHuman
      (.commissionedNonemployee .paidInvoice .partialOrUnclear)).copyright = .unknown := by decide

theorem neg_delayedRegistration_noFilingBasedFifthWindowOrAssumedExtension :
    dauSchedule (.validRegistration 0 8) .extension .ordinary =
      ⟨.unknown, .requiredWithEvidence 68 80⟩ ∧
    dauSchedule (.validRegistration 8 0) .ordinary .ordinary = ⟨.unknown, .unknown⟩ := by decide

theorem neg_unresolvedDeviceOrConduct_noPosConclusion :
    (posAssessment ⟨.sell, .unknown, .neither⟩ true).exposure = .unknown ∧
    (posAssessment ⟨.unknown, .capableOf, .neither⟩ false).exposure = .unknown := by decide

end PhComplianceLean.Modules.SoftwareIpLiability
