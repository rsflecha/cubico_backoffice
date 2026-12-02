# Canal Vinted — desenho curto (aprovado pelo Rui a 2026-12-02)

## Porquê
O Rui também vende na Vinted. As vendas de lá têm de entrar no backoffice como as do
Instagram e do Facebook (à mão), com o lucro certo.

## Como vende na Vinted (palavras do Rui)
- O cliente paga o envio (à Vinted).
- O cliente escolhe por onde quer enviar.

## O que se faz
1. **Canal Vinted:** migração 018 (`channels`: `vinted`, «Vinted», taxas 0, não automático),
   `seed.sql` e o canal no modo demo. Aparece sozinho em «Criar encomenda» (lá estão todos os
   canais não automáticos).
2. **Entrega «Envio pela Vinted»:** usa o `delivery_method = 'other'` que já existe na base e na
   API e nunca foi usado. Portes cobrados 0 € e portes pagos 0 € (a API já faz assim para `other`).
   Não pede morada. Campo opcional «Transportadora» (CTT, InPost…) guardado em `carrier_name`.
   Só aparece quando a origem é Vinted; com a Vinted vem já escolhida.
3. **Taxas a 0 % (escolha do Claude):** as taxas atuais da Vinted Pro em Portugal não foram
   confirmadas; o Rui preenche-as em Custos e preços → Taxas quando souber.

## Fora
- Entrada automática das vendas da Vinted (não há API pública para vendedores).
- Código de seguimento.

## Abordagens consideradas
- **«Outro» já existente (escolhida):** sem mudar a estrutura das encomendas.
- Novo valor `vinted` no ENUM `delivery_method`: obrigava a alterar a tabela `orders` e o código
  que lê o ENUM, para o mesmo resultado.
- Usar «Envio CTT» com portes a 0 à mão: fácil de esquecer, e o lucro ficava errado sem aviso.
