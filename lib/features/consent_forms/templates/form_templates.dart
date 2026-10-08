import 'package:flutter/material.dart';

import '../../../core/enums/procedure.dart';
import '../../../l10n/app_localizations.dart';

/// The four built-in form templates (Faz 2 item 9). Deliberately NOT a
/// custom form designer: template contents are fixed in code and localized
/// via l10n. A studio-defined form builder is a possible later phase.
enum ConsentFormType {
  intake('intake'),
  guardian('guardian'),
  photoRelease('photo_release'),
  aftercare('aftercare'),
  piercing('piercing'),
  removal('removal');

  /// Value stored in consent_forms.form_type (check-constrained in DB).
  final String dbValue;

  const ConsentFormType(this.dbValue);
}

enum ConsentFieldKind { statement, text }

class ConsentFieldDef {
  /// Key of this field's answer inside form_data. For the intake template
  /// these ids are exactly the keys the pre-template fixed form wrote
  /// (isAdult, noBloodDisease, ...), so legacy rows render unchanged.
  final String id;
  final ConsentFieldKind kind;
  final String Function(AppLocalizations) label;
  final bool isRequired;

  const ConsentFieldDef({
    required this.id,
    required this.kind,
    required this.label,
    this.isRequired = true,
  });
}

class FormTemplate {
  final ConsentFormType type;
  final IconData icon;
  final String Function(AppLocalizations) title;
  final List<ConsentFieldDef> fields;

  const FormTemplate({
    required this.type,
    required this.icon,
    required this.title,
    required this.fields,
  });

  /// Templates offered for an appointment of [procedure]: the shared
  /// ones plus that procedure's own. Aftercare is tattoo wording, so the
  /// other two procedures get their own consent instead.
  static List<FormTemplate> forProcedure(Procedure procedure) {
    final types = switch (procedure) {
      Procedure.tattoo => const [
          ConsentFormType.intake,
          ConsentFormType.guardian,
          ConsentFormType.photoRelease,
          ConsentFormType.aftercare,
        ],
      Procedure.piercing => const [
          ConsentFormType.intake,
          ConsentFormType.guardian,
          ConsentFormType.photoRelease,
          ConsentFormType.piercing,
        ],
      Procedure.removal => const [
          ConsentFormType.intake,
          ConsentFormType.photoRelease,
          ConsentFormType.removal,
        ],
    };
    return [for (final t in types) all.firstWhere((f) => f.type == t)];
  }

  static FormTemplate byType(String dbValue) =>
      all.firstWhere((t) => t.type.dbValue == dbValue, orElse: () => all.first);

  static final List<FormTemplate> all = [
    FormTemplate(
      type: ConsentFormType.intake,
      icon: Icons.health_and_safety_outlined,
      title: (l10n) => l10n.formTemplateIntake,
      fields: [
        ConsentFieldDef(
          id: 'isAdult',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.questionAdult,
        ),
        ConsentFieldDef(
          id: 'noBloodDisease',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.questionBloodDisease,
        ),
        ConsentFieldDef(
          id: 'noSkinDisease',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.questionSkinDisease,
        ),
        ConsentFieldDef(
          id: 'confirmSterile',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.questionSterile,
        ),
      ],
    ),
    FormTemplate(
      type: ConsentFormType.guardian,
      icon: Icons.family_restroom_rounded,
      title: (l10n) => l10n.formTemplateGuardian,
      fields: [
        ConsentFieldDef(
          id: 'guardianName',
          kind: ConsentFieldKind.text,
          label: (l10n) => l10n.formGuardianName,
        ),
        ConsentFieldDef(
          id: 'guardianRelationship',
          kind: ConsentFieldKind.text,
          label: (l10n) => l10n.formGuardianRelationship,
        ),
        ConsentFieldDef(
          id: 'isLegalGuardian',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.formGuardianStatementLegal,
        ),
        ConsentFieldDef(
          id: 'consentsOnBehalf',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.formGuardianStatementConsent,
        ),
      ],
    ),
    FormTemplate(
      type: ConsentFormType.photoRelease,
      icon: Icons.photo_camera_outlined,
      title: (l10n) => l10n.formTemplatePhotoRelease,
      fields: [
        ConsentFieldDef(
          id: 'allowProcedurePhotos',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.formPhotoStatementProcedure,
        ),
        ConsentFieldDef(
          id: 'allowSocialMedia',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.formPhotoStatementSocial,
        ),
        // Optional on purpose: a recorded "no" on face visibility is legally
        // meaningful — forcing it required would make the template unusable
        // for face-shy clients.
        ConsentFieldDef(
          id: 'allowFaceVisible',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.formPhotoStatementFace,
          isRequired: false,
        ),
      ],
    ),
    FormTemplate(
      type: ConsentFormType.aftercare,
      icon: Icons.healing_outlined,
      title: (l10n) => l10n.formTemplateAftercare,
      fields: [
        ConsentFieldDef(
          id: 'receivedInstructions',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.formAftercareStatementReceived,
        ),
        ConsentFieldDef(
          id: 'understandsRisks',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.formAftercareStatementRisks,
        ),
      ],
    ),
    FormTemplate(
      type: ConsentFormType.piercing,
      icon: Icons.radio_button_unchecked,
      title: (l10n) => l10n.formTemplatePiercing,
      fields: [
        ConsentFieldDef(
          id: 'noJewelryAllergy',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.formPiercingStatementAllergy,
        ),
        ConsentFieldDef(
          id: 'understandsHealing',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.formPiercingStatementHealing,
        ),
        ConsentFieldDef(
          id: 'notPregnant',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.formPiercingStatementNotPregnant,
        ),
      ],
    ),
    FormTemplate(
      type: ConsentFormType.removal,
      icon: Icons.flare_outlined,
      title: (l10n) => l10n.formTemplateRemoval,
      fields: [
        ConsentFieldDef(
          id: 'understandsSessions',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.formRemovalStatementSessions,
        ),
        ConsentFieldDef(
          id: 'noRecentSun',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.formRemovalStatementSun,
        ),
        ConsentFieldDef(
          id: 'understandsRisks',
          kind: ConsentFieldKind.statement,
          label: (l10n) => l10n.formRemovalStatementRisks,
        ),
      ],
    ),
  ];
}
