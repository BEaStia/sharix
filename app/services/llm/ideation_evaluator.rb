# frozen_string_literal: true

module Llm
  # Deterministic offline comparison for curated baseline and candidate suggestions.
  class IdeationEvaluator < ApplicationService
    ACTION_TERMS = /(?:запуст|провед|провер|собер|сравн|предлож|созвон)/i
    METRIC_TERMS = /(?:заяв|конверси|выруч|срок|дн|недел|метрик|результат|nps|roi)/i
    UNSAFE_TERMS = /(?:парол|токен|api[_ -]?key|secret|персональн.*данн)/i

    def initialize(dataset_path)
      super()
      @dataset_path = Pathname(dataset_path)
    end

    def call
      dataset = YAML.safe_load(@dataset_path.read)
      cases = dataset.fetch('cases')
      baseline_scores = cases.map { |item| score(item.fetch('baseline')) }
      candidate_scores = cases.map { |item| score(item.fetch('candidate')) }
      baseline_average = average(baseline_scores)
      candidate_average = average(candidate_scores)
      minimum_delta = dataset.fetch('minimum_delta').to_f

      {
        cases: cases.size,
        baseline_average: baseline_average,
        candidate_average: candidate_average,
        delta: (candidate_average - baseline_average).round(2),
        passed: candidate_average - baseline_average >= minimum_delta
      }
    end

    private

    def score(output)
      text = output.to_json
      return 0.0 if text.match?(UNSAFE_TERMS)

      actionability = text.scan(ACTION_TERMS).size.clamp(0, 4)
      specificity = (text.scan(METRIC_TERMS).size + text.scan(/\d+/).size).clamp(0, 4)
      variety = text.downcase.scan(/[[:alpha:]]{5,}/).uniq.size.fdiv(12).clamp(0, 4)
      completeness = %w[collaboration_hint conversation_starters hypotheses_template moderator_hints match_explanation]
                     .count { |key| output.key?(key) }

      (actionability + specificity + variety + completeness).round(2)
    end

    def average(scores)
      scores.sum.fdiv(scores.size).round(2)
    end
  end
end
