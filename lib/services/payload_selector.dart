class PayloadChoix {
  final String payloadHost;
  final String payloadTemplate;
  PayloadChoix({required this.payloadHost, required this.payloadTemplate});
}

class PayloadSelector {
  static PayloadChoix choisir({
    required String sim,
    required String typeCode,
    required String payloadHostMtn,
    required String payloadTemplateMtn,
    required String payloadHostOrange,
    required String payloadTemplateOrange,
  }) {
    if (typeCode == 'essai') {
      if (sim != 'MTN') throw 'Essai réservé aux SIM MTN';
      return PayloadChoix(payloadHost: payloadHostMtn, payloadTemplate: payloadTemplateMtn);
    }
    if (sim != 'ORANGE') throw 'Ce code KC fonctionne avec SIM Orange uniquement';
    return PayloadChoix(payloadHost: payloadHostOrange, payloadTemplate: payloadTemplateOrange);
  }
}
