# Decisão de arquitetura: Amazon RDS para PostgreSQL

**Status:** Aprovada para a POC  
**Escopo:** Arquitetura e infraestrutura Terraform do RDS; recursos AWS ainda não foram provisionados

## Contexto

O GarageFlow está iniciando a separação da infraestrutura de banco de dados em um repositório próprio e migrará seu modelo de persistência para PostgreSQL. A infraestrutura atual da aplicação ainda provisiona MongoDB 7 em uma instância EC2 com Docker, em conjunto com os recursos de VPC e EKS do ambiente `dev`. A aplicação e a pipeline existentes ainda têm dependências de MongoDB.

Este registro define a plataforma de destino e os princípios que guiarão a implementação Terraform no repositório separado de infraestrutura do banco. Ele não altera nem substitui a infraestrutura geral da aplicação e não representa um plano de migração de dados ou de código da aplicação.

## Decisão

Adotar **Amazon RDS for PostgreSQL** como serviço gerenciado para o banco relacional do GarageFlow.

O RDS é preferido a manter PostgreSQL em EC2 porque transfere para o serviço gerenciado parte das tarefas operacionais de banco — provisionamento, manutenção, backups automatizados e mecanismos de alta disponibilidade — e reduz a necessidade de administrar sistema operacional, instalação, atualizações e armazenamento de dados manualmente. O Terraform continuará sendo usado para declarar e gerenciar a infraestrutura.

## Diretrizes de arquitetura

As diretrizes abaixo orientam o código Terraform da POC:

- **Rede privada:** instância sem endereço público, em DB subnet group com subnets privadas distribuídas por pelo menos duas Availability Zones. O acesso deverá ocorrer pela rede da VPC.
- **Acesso mínimo:** Security Group do RDS permitirá TCP/5432 somente a partir da identidade de rede dos workloads do EKS. A origem exata — Security Group dos nós ou dos pods — deverá corresponder à configuração de rede efetivamente escolhida para o cluster.
- **Criptografia:** criptografia em repouso com KMS e conexões TLS entre a aplicação e o banco. Certificados e validação do servidor deverão ser tratados na configuração da aplicação.
- **Credenciais:** não incluir senhas em código, manifests versionados, arquivos `tfvars` commitados, outputs Terraform ou logs. O RDS gera e gerencia a senha mestra no Secrets Manager; nenhum valor de senha é exportado como output.
- **Segregação:** o repositório de banco terá bucket/state e ciclo de vida próprios. A infraestrutura geral será implantada primeiro; os IDs de VPC, subnets privadas e Security Group do EKS serão passados manualmente por `tfvars` local. Este repositório não declara nem gerencia esses recursos compartilhados.
- **Configuração do PostgreSQL:** fixar uma versão major suportada após verificar compatibilidade com o driver, a aplicação e as migrations; usar parameter group compatível com essa versão e planejar atualizações em janela controlada.
- **Observabilidade:** planejar publicação de logs e métricas, alarmes de disponibilidade e capacidade, e visibilidade de conexões e armazenamento usando os recursos do RDS e CloudWatch.
- **Conexão da aplicação:** usar o endpoint DNS do RDS e a porta 5432; não depender de IP fixo ou descoberta da instância por tags.

## Baseline efêmero da POC

| Ambiente | Disponibilidade | Retenção e ciclo de vida |
| --- | --- | --- |
| Desenvolvimento (`dev`) | Single-AZ | Sem backup automatizado ou snapshot final; deletion protection desabilitada. Criar para a demonstração/teste e executar `terraform destroy` ao final. |
| Produção da POC (`prod-poc`) | Single-AZ | Mesma política efêmera de `dev`; este ambiente não é produção persistente e não oferece alta disponibilidade nem recuperação de dados. |

Os dados PostgreSQL não precisam sobreviver ao período diário de demonstração. O `destroy` dos roots de ambiente remove o RDS sem snapshot final. A senha mestra gerenciada pelo RDS também não deve ser reutilizada fora do ciclo de vida do banco.

O bucket Terraform é de ciclo de vida separado: permanece após o `destroy` do banco, usa versionamento S3 e expira versões não atuais após sete dias. O versionamento do state não é backup nem retenção dos dados PostgreSQL.

Para uma futura produção persistente, reavaliar Multi-AZ, retenção de backups, snapshots, deletion protection, sizing, janela de manutenção, monitoramento e recuperação entre regiões. As classes de instância da POC são somente referências iniciais e não foram validadas por teste de carga.

## Justificativa e trade-offs

- **Menor carga operacional:** não será necessário manter o sistema operacional e o processo de instalação/atualização do banco em uma EC2 dedicada.
- **Ciclo descartável:** a execução curta e a ausência de retenção simplificam a limpeza e reduzem o custo da POC, mas qualquer dado não exportado antes do `destroy` é perdido.
- **Isolamento de segurança:** a arquitetura proposta mantém o banco privado e restringe a conectividade à aplicação.
- **Custo versus disponibilidade:** Single-AZ evita pagar por uma réplica standby em um ambiente deliberadamente indisponível fora da janela de demonstração. Essa escolha não é adequada para produção com SLA de disponibilidade.
- **Menor controle de baixo nível:** RDS limita o acesso ao sistema operacional e a algumas configurações do servidor. Os parâmetros necessários devem ser suportados pelo serviço e configurados por parameter group.
- **Serviço regional:** Multi-AZ não substitui uma estratégia de disaster recovery entre regiões.

## Dependências e ordem de execução

1. Criar o bucket S3 de state pelo root bootstrap local, migrar esse state para uma key bootstrap dedicada e manter o bucket fora do ciclo `destroy` dos bancos.
2. Aplicar primeiro o repositório geral da aplicação e obter VPC, IDs de subnets privadas do banco em pelo menos duas AZs e o SG de origem autorizado.
3. Preencher `tfvars` locais (ignorados pelo Git) e aplicar um root RDS por vez. O bucket S3 contém keys de state distintas para `dev` e `prod-poc`.
4. Ao final da demonstração, executar `terraform destroy` somente no root do ambiente de banco. Não executar destroy no state geral nem no bucket de state.
5. O módulo valida que as subnets pertencem à VPC, cobrem ao menos duas AZs e não possuem rota direta para Internet Gateway. A VPC atualmente observada no projeto da aplicação só possui subnets públicas; o RDS não poderá ser aplicado até a infraestrutura geral fornecer subnets privadas adequadas.
6. Atualizar posteriormente CI/CD, Docker Compose e manifests/configuração da aplicação para PostgreSQL.
7. Criar migrations, migrar dados/IDs, validar consistência e planejar cutover/rollback em uma etapa separada.

Até que a infraestrutura geral, a conectividade da aplicação e o plano de migração sejam implementados e validados, a aplicação existente continua usando MongoDB. Esta POC de RDS provisiona somente o recurso de banco e seus recursos diretamente dependentes.
